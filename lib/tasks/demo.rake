namespace :demo do
  desc "Delete expired demo schools and their disposable sample data"
  task cleanup: :environment do
    DemoWorkspace.purge_expired!
    puts "Expired demo data removed."
  end
end
