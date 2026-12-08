namespace :titles do
  desc "Fill in blank game details on every title from IGDB/Wikidata (never overwrites): bin/rails titles:refresh_metadata"
  task refresh_metadata: :environment do
    counts = Hash.new(0)

    Title::MetadataRefresh.fill_blanks_for_all(Title.alphabetical) do |title, result, refresh|
      counts[result] += 1
      case result
      when :updated then puts "Updated   #{title.name}: #{refresh.applied.map(&:attribute).join(", ")}"
      when :unmatched then puts "Skipped   #{title.name}: no single matching game, so pick one with its Refresh metadata button"
      when :failed then puts "Failed    #{title.name}: #{title.errors.full_messages.to_sentence.presence || "the game databases didn't answer"}"
      end
    end

    puts "#{counts[:updated]} updated, #{counts[:unchanged]} already complete, #{counts[:unmatched]} skipped, #{counts[:failed]} failed."
  end

  desc "Link titles to their Steam store pages where one game matches for certain (never overwrites): bin/rails titles:link_steam"
  task link_steam: :environment do
    counts = Hash.new(0)

    Title::SteamLink.link_all(Title.alphabetical) do |title, result, link|
      counts[result] += 1
      case result
      when :linked then puts "Linked    #{title.name}: #{link.app.name} (#{link.app.url})"
      when :unmatched then puts "Skipped   #{title.name}: not on Steam, or no certain match, so check its Find on Steam page"
      when :failed then puts "Failed    #{title.name}: #{title.errors.full_messages.to_sentence.presence || "the Steam store didn't answer"}"
      end
    end

    puts "#{counts[:linked]} linked, #{counts[:unmatched]} skipped, #{counts[:failed]} failed."
  end

  desc "Fetch what each title sells for from PriceCharting, Mercari (needs scrappa.key) and eBay (needs ebay.client_id and client_secret): bin/rails titles:refresh_prices"
  task refresh_prices: :environment do
    abort "No price sources: add the Scrappa key or eBay keys with bin/rails credentials:edit (see README, Market value)" if PriceGuide.sources.empty?

    counts = Hash.new(0)
    Title::PriceRefresh.refresh_all(Title.alphabetical) do |title, result, refresh|
      counts[result] += 1
      case result
      when :updated then puts "Updated   #{title.name}: #{refresh.summary}"
      when :unmatched then puts "Skipped   #{title.name}: #{refresh.summary}"
      when :failed then puts "Failed    #{title.name}: #{refresh.summary}"
      end
      puts "          Pick its game on #{title.name}'s Find on PriceCharting page in the admin" if refresh.needs_pricecharting_pick?
    end

    puts "#{counts[:updated]} updated, #{counts[:unmatched]} skipped, #{counts[:failed]} failed."
  end
end
