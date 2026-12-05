# Please see the LICENSE.GPL file for copyright and distribution information
module RMan
  # Reports of a service (parameter t). The key is the key of the engine.
  #
  # Services answer with the lists that are described in the report contract:
  #   reports:    id, name, description, type (email or binary), pages
  #   parameters: name, description, type (enumeration or integer), length,
  #               data (enumeration: lines with value=text)
  class Context
    attr_reader :r, :service

    def initialize(r) #{{{
      @r = r
      key = r.raw('t').to_s
      raise CEWebS::Error.new('service not known',404) unless CEWebS::key?(key)
      @service = XML::Smart.open(CEWebS::data(r.key,'Services.xml')).find("/services/service[@key='#{key}']").first
      raise CEWebS::Error.new('service not known',404) if @service.nil?
    end #}}}

    def strings; @strings ||= XML::Smart.open(STRINGS).lfind('/strings/strings',@r.language); end

    # nil if the service has no reports
    def remote #{{{
      url = XML::Smart.open(CEWebS::data('services.xml')).find('/services/service').find { |s| s.attributes['id'] == @service.attributes['id'] }&.sfind('report').to_s
      return nil if url == ''
      @remote ||= CEWebS::Remote.new("#{url.sub(/\/+\z/,'')}/#{@service.attributes['instance']}",@service.attributes['key'],:user => @r.user,:language => @r.language)
    end #}}}

    def reports; @reports ||= remote.list(''); end
    def report #{{{
      @report ||= reports.find { |e| e[:id] == @r.raw('report') } || raise(CEWebS::Error.new('report not known',404))
    end #}}}

    # everything that has been entered, with and without prefix
    def values; @r.parameters.select { |p| p.name.start_with?('value_') }.map { |p| [p.name,p.raw] }; end
    def result; remote.call(:post,report[:id],values.map { |n,v| [n.delete_prefix('value_'),v] }); end

    def link(mode,command,parameters={}); CEWebS::View::link(mode,command,{ :t => @r.raw('t') }.merge(parameters)); end
    def start(report) #{{{
      return link('document','parameters',:report => report[:id],:num => 0) if report[:pages].to_i > 0
      final(report)
    end #}}}
    def final(report) #{{{
      report[:type] == 'email' ? link('document','email',:report => report[:id]) : link('file','download',:report => report[:id])
    end #}}}

    def breadcrumbs #{{{
      ret = [{ :href => link('document','show'), :text => @service.to_s }]
      ret << { :href => start(report), :text => report[:name] } if @r.raw('report')
      ret
    end #}}}
  end

  class View < CEWebS::View
    def initialize(c); @c = c; end
    def s(name); @c.strings.sfind(name); end

    def message(name); div_ s(name); end

    def show #{{{
      cell = { :class => 'margin-left-huge margin-right-huge' }
      table_ :class => 'border' do
        tr_ :class => 'important' do
          %w{description actions details}.each { |n| td_ s(n), cell }
          nil
        end
        @c.reports.each do |report|
          tr_ do
            td_ report[:name], cell
            td_(:class => 'margin-left-huge nowrap') { a_peg_ s(report[:type] == 'email' ? 'email' : 'view'), :href => @c.start(report) }
            td_ report[:description], cell
          end
        end
        nil
      end
    end #}}}

    def parameters(num) #{{{
      last = num + 1 >= @c.report[:pages].to_i
      action = last ? @c.final(@c.report) : @c.link('document','parameters',:report => @c.report[:id],:num => num + 1)
      given = @c.values
      form_ :method => 'post', :action => action do
        given.each { |name,value| input_ :type => 'hidden', :name => "CEWebS_#{name}", :value => h_!(value) }
        table_ do
          @c.remote.list("#{@c.report[:id]}/pages/#{num}",given.map { |n,v| [n.delete_prefix('value_'),v] }).each do |p|
            tr_ do
              td_ p[:description], :class => 'align-vertical-center margin-right-huge'
              td_ { field(p) }
            end
          end
          tr_ do
            td_
            td_ :class => 'margin-top-big' do
              input_ :type => 'submit', :value => h_!(s('next'))
              input_ :type => 'reset', :value => h_!(s('reset'))
            end
          end
        end
      end
    end #}}}
    def field(p) #{{{
      name = h_!("CEWebS_value_#{p[:name]}")
      if p[:type] == 'enumeration'
        select_ :name => name, :class => 'size-xxl' do
          p[:data].to_s.each_line(:chomp => true) do |d|
            value, text = d.split('=',2)
            option_ text.to_s, :value => h_!(value)
          end
          nil
        end
      else
        input_ :class => 'size-xxl', :type => 'text', :name => name, :maxlength => p[:length], :value => h_!(p[:data])
      end
    end #}}}

    def email(addresses) #{{{
      p_ s('mail')
      div_ :class => 'border background-baseB' do
        a_ addresses.join(', '), :href => h_!("mailto:?bcc=#{addresses.join(',')}")
        nil
      end
    end #}}}
  end

  class Delivery < CEWebS::Delivery
    def authorized?(r); CEWebS::key?(r.key) && File.directory?(CEWebS::data(r.key)); end

    def prepare(r) #{{{
      %w{show parameters email download}.include?(r.command) ? CEWebS::Prepare.new(:cachekey => '',:authenticate => true) : unknown(r)
    end #}}}

    def document(r) #{{{
      c = Context.new(r)
      view = View.new(c)
      return CEWebS::Document.new(:content => view.render([:message,'reportnotavailable'])) if c.remote.nil?
      content = case r.command
        when 'show';       view.render(:show)
        when 'parameters'; view.render([:parameters,r.raw('num').to_i])
        when 'email'
          view.render([:email,c.result[1].dup.force_encoding('UTF-8').gsub('mailto:','').split(',').map(&:strip).reject(&:empty?)])
        else unknown(r)
      end
      CEWebS::Document.new(:content => content, :breadcrumbs => c.breadcrumbs)
    end #}}}

    def file(r) #{{{
      unknown(r) unless r.command == 'download'
      c = Context.new(r)
      raise CEWebS::Error.new(c.strings.sfind('reportnotavailable'),404) if c.remote.nil?
      _, body, headers = c.result
      CEWebS::File_.new(:content => body, :name => CGI.unescape(headers['CEWEBS_NAME'].to_s), :mime => headers['CONTENT_TYPE'] || 'application/octet-stream')
    end #}}}
  end
end
