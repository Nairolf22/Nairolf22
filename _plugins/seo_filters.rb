require 'cgi'

module EscapeArchiveSEOFilters
  # Strip HTML, collapse whitespace, decode common entities, and truncate cleanly
  # at a word boundary without cutting mid-word.
  def truncate_seo(input, max_len = 155)
    return '' if input.nil?

    max_len = max_len.to_i
    text = input.to_s
    text = text.gsub(/<[^>]+>/, ' ')
    text = CGI.unescapeHTML(text)
    text = text.gsub(/\s+/, ' ').strip

    return text if text.length <= max_len

    limit = [max_len - 1, 1].max
    cut = text[0, limit]
    last_space = cut.rindex(' ')
    cut = cut[0, last_space] if last_space && last_space > (limit * 0.5).to_i
    cut = cut.sub(/[\s,;:\-–—.!?]+$/, '')
    "#{cut}…"
  end

  # Calculate average score of the 5 review criteria.
  # Accepts either a Jekyll::Document or a Hash (Liquid Drop).
  def review_avg(review)
    data = extract_data(review)
    return 0.0 if data.nil? || data['pending'] == true || data['planned'] == true

    ratings = data['ratings']
    return 0.0 unless ratings.is_a?(Hash)

    keys = %w[atmosphere story puzzles scenery gamemaster]
    scores = keys.map do |k|
      entry = ratings[k]
      entry.is_a?(Hash) ? entry['score'].to_f : 0.0
    end
    scores.sum / 5.0
  end

  # Sort reviews: completed first (by rating desc, then visit_date desc),
  # followed by planned/pending (by visit_date desc).
  def sort_by_rating(reviews)
    return [] unless reviews.respond_to?(:sort_by)

    reviews.sort_by do |doc|
      data = extract_data(doc) || {}
      is_done = (data['pending'] == true || data['planned'] == true) ? 0 : 1
      avg = is_done == 1 ? review_avg(doc) : -1.0
      date_str = data['visit_date'].to_s
      [-is_done, -avg, -date_str.tr('-', '').to_i]
    end
  end

  # Find up to `limit` related completed reviews excluding current page and same provider.
  # Returns array of hashes: { 'doc' => doc, 'distance_km' => Integer or nil }.
  def related_reviews(all_reviews, current_page, limit = 4)
    return [] unless all_reviews.respond_to?(:each)

    curr = extract_data(current_page) || {}
    curr_url = curr['url'].to_s
    curr_url = current_page.url.to_s if curr_url.empty? && current_page.respond_to?(:url)
    curr_provider = curr['provider'].to_s.strip.downcase
    curr_city = (curr.dig('location', 'city') || '').to_s.strip.downcase
    curr_online = curr['online'] == true
    curr_lat = curr.dig('location', 'lat')
    curr_lng = curr.dig('location', 'lng')

    candidates = all_reviews.reject do |doc|
      d = extract_data(doc) || {}
      d_url = doc.respond_to?(:url) ? doc.url.to_s : d['url'].to_s
      d_provider = d['provider'].to_s.strip.downcase
      d['pending'] == true || d['planned'] == true || d_url == curr_url || (!curr_provider.empty? && d_provider == curr_provider)
    end

    if curr_online
      online_matches = candidates.select { |d| (extract_data(d) || {})['online'] == true }
      other_matches = candidates.reject { |d| (extract_data(d) || {})['online'] == true }
      sorted = sort_by_rating(online_matches) + sort_by_rating(other_matches)
      return sorted.first(limit.to_i).map { |doc| { 'doc' => doc, 'distance_km' => nil } }
    end

    if curr_lat.nil? || curr_lng.nil?
      return sort_by_rating(candidates).first(limit.to_i).map { |doc| { 'doc' => doc, 'distance_km' => nil } }
    end

    scored = candidates.map do |doc|
      d = extract_data(doc) || {}
      d_city = (d.dig('location', 'city') || '').to_s.strip.downcase
      d_online = d['online'] == true
      d_lat = d.dig('location', 'lat')
      d_lng = d.dig('location', 'lng')
      avg = review_avg(doc)

      if d_online || d_lat.nil? || d_lng.nil?
        { 'doc' => doc, 'distance_km' => nil, 'same_city' => false, 'sort_bucket' => 2, 'avg' => avg }
      else
        km = haversine_km(curr_lat.to_f, curr_lng.to_f, d_lat.to_f, d_lng.to_f)
        same_city = (!curr_city.empty? && d_city == curr_city)
        bucket = same_city ? 0 : (km <= 150.0 ? 1 : 2)
        {
          'doc' => doc,
          'distance_km' => (km <= 150.0 ? km.round : nil),
          'raw_km' => km,
          'same_city' => same_city,
          'sort_bucket' => bucket,
          'avg' => avg
        }
      end
    end

    sorted = scored.sort_by do |item|
      if item['sort_bucket'] == 0
        [0, -item['avg'], 0]
      elsif item['sort_bucket'] == 1
        [1, item['raw_km'], -item['avg']]
      else
        [2, -item['avg'], 0]
      end
    end

    sorted.first(limit.to_i).map do |item|
      { 'doc' => item['doc'], 'distance_km' => item['distance_km'] }
    end
  end

  # Find up to `limit` completed reviews in nearby OTHER physical cities.
  # Returns array of hashes: { 'doc' => doc, 'distance_km' => Integer or nil }.
  def nearby_city_reviews(all_reviews, city_name, limit = 4)
    return [] unless all_reviews.respond_to?(:each)

    target_city = city_name.to_s.strip.downcase
    city_coords = []

    all_reviews.each do |doc|
      d = extract_data(doc) || {}
      next if d['online'] == true
      c = (d.dig('location', 'city') || '').to_s.strip.downcase
      next unless c == target_city
      lat = d.dig('location', 'lat')
      lng = d.dig('location', 'lng')
      city_coords << [lat.to_f, lng.to_f] if lat && lng
    end

    candidates = all_reviews.reject do |doc|
      d = extract_data(doc) || {}
      c = (d.dig('location', 'city') || '').to_s.strip.downcase
      d['pending'] == true || d['planned'] == true || d['online'] == true || c == target_city
    end

    if city_coords.empty?
      return sort_by_rating(candidates).first(limit.to_i).map { |doc| { 'doc' => doc, 'distance_km' => nil } }
    end

    ref_lat = city_coords.map(&:first).sum / city_coords.size.to_f
    ref_lng = city_coords.map(&:last).sum / city_coords.size.to_f

    scored = candidates.map do |doc|
      d = extract_data(doc) || {}
      lat = d.dig('location', 'lat')
      lng = d.dig('location', 'lng')
      avg = review_avg(doc)
      if lat.nil? || lng.nil?
        { 'doc' => doc, 'distance_km' => nil, 'raw_km' => 99999.0, 'bucket' => 1, 'avg' => avg }
      else
        km = haversine_km(ref_lat, ref_lng, lat.to_f, lng.to_f)
        {
          'doc' => doc,
          'distance_km' => (km <= 100.0 ? km.round : nil),
          'raw_km' => km,
          'bucket' => (km <= 100.0 ? 0 : 1),
          'avg' => avg
        }
      end
    end

    sorted = scored.sort_by do |item|
      if item['bucket'] == 0
        [0, item['raw_km'], -item['avg']]
      else
        [1, -item['avg'], item['raw_km']]
      end
    end

    sorted.first(limit.to_i).map do |item|
      { 'doc' => item['doc'], 'distance_km' => item['distance_km'] }
    end
  end

  private

  def extract_data(obj)
    return nil if obj.nil?
    return obj.data if obj.respond_to?(:data)
    return obj if obj.is_a?(Hash)
    return obj.to_liquid.to_h if obj.respond_to?(:to_liquid) && obj.to_liquid.respond_to?(:to_h)

    nil
  rescue StandardError
    nil
  end

  def haversine_km(lat1, lon1, lat2, lon2)
    rad = Math::PI / 180.0
    r = 6371.0
    dlat = (lat2 - lat1) * rad
    dlon = (lon2 - lon1) * rad
    a = Math.sin(dlat / 2.0)**2 +
        Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dlon / 2.0)**2
    2.0 * r * Math.atan2(Math.sqrt(a), Math.sqrt(1.0 - a))
  end
end

Liquid::Template.register_filter(EscapeArchiveSEOFilters)
