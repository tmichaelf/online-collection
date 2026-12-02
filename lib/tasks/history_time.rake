namespace :history_time do
  desc "Import History Time issues and covers from the Karwansaray Publishers shop (safe to run again): bin/rails history_time:import"
  task import: :environment do
    counts = Hash.new(0)

    HistoryTime::ShopImport.new.run do |result, subject|
      counts[result] += 1
      case result
      when :added then puts "Added     #{subject.name}"
      when :updated then puts "Updated   #{subject.name}"
      when :skipped then puts "Skipped   #{subject}: not a numbered issue"
      when :failed then puts "Failed    #{subject}"
      end
    end

    puts "#{counts[:added]} added, #{counts[:updated]} updated, #{counts[:unchanged]} unchanged, #{counts[:skipped]} skipped, #{counts[:failed]} failed."
  rescue HistoryTime::Shop::Error => error
    abort "The import stopped: #{error.message}"
  end
end
