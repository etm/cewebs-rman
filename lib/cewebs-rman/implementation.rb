# Please see the LICENSE.GPL file for copyright and distribution information
require 'cewebs-servicesbase/service'
require_relative 'delivery'

module RMan
  SERVER = CEWebS::declaration(File.join(__dir__,'implementation.xml'))

  # The RMan knows the same engines and services as the AMan, opts[:aman] is its directory
  def self::implementation(opts) #{{{
    CEWebS::data_dir = File.expand_path(File.join(opts[:aman],'data'),opts[:basepath])
    const_set(:STRINGS,File.join(opts[:basepath],'data','strings.xml'))

    Proc.new do
      interface 'delivery', &CEWebS::delivery(RMan::Delivery.new)
    end
  end #}}}
end
