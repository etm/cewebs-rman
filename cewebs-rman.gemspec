Gem::Specification.new do |s|
  s.name             = "cewebs-rman"
  s.version          = "2.0.2"
  s.platform         = Gem::Platform::RUBY
  s.license          = "GPL-3.0-or-later"
  s.summary          = "Report manager of CEWebS"

  s.description      = "Shows the reports of services. Uses the data of the administration manager (cewebs-aman)."

  s.files            = Dir['{server/**/*,tools/**/*,lib/**/*}'] + %w(LICENSE.GPL Rakefile cewebs-rman.gemspec README.md AUTHORS)
  s.require_path     = 'lib'
  s.extra_rdoc_files = ['README.md']
  s.bindir           = 'tools'
  s.executables      = ['cewebs-rman']

  s.required_ruby_version = '>=3.2'

  s.authors          = ['Juergen eTM Mangler']
  s.email            = 'juergen.mangler@gmail.com'
  s.homepage         = 'http://www.cewebs.org'

  s.add_runtime_dependency 'cewebs-servicesbase', '~> 3.0', '>= 3.0.2'
  s.add_runtime_dependency 'cewebs-aman', '~> 2.0'
end
