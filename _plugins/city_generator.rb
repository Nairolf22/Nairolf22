module CityPageGenerator
  class CityPage < Jekyll::Page
    def initialize(site, base, city, city_docs)
      @site = site
      @base = base
      dir_name = Utils.slugify(city) # Macht aus "Mönchengladbach" -> "moenchengladbach"
      @dir = File.join('city', dir_name)
      @name = 'index.html'

      self.process(@name)
      self.read_yaml(File.join(base, '_layouts'), 'city_hub.html')

      finished_docs = city_docs.reject { |doc| doc.data['pending'] == true || doc.data['planned'] == true }

      # Hier übergeben wir die Stadt an das Layout
      self.data['city'] = city

      # Leere Städte (nur pending/planned) auf noindex setzen & aus der Sitemap ausschließen
      self.data['noindex'] = true if finished_docs.empty?

      # Wahrheitsgemäßes last_modified_at aus dem jüngsten abgeschlossenen Testbericht
      latest_date = finished_docs.map { |doc| doc.data['visit_date'] }.compact.max
      self.data['last_modified_at'] = latest_date if latest_date

      # Kompaktes SEO-Title-Template (<= 60 Zeichen zusammen mit layout)
      self.data['title'] = "Escape Rooms in #{city} – Tests & Ranking"

      # Aussagekräftige Meta-Description
      self.data['description'] =
        if finished_docs.size >= 2
          "Alle #{finished_docs.size} getesteten Escape Rooms in #{city} im Vergleich: Echte Bewertungen, Geheimtipps & Rangliste vom Tester-Team Die Anrufbeantworter."
        else
          "Escape Rooms in #{city} im unabhängigen Test: Ehrliche Erfahrungsberichte, Bewertungen & Empfehlungen in #{city} und Umgebung im Überblick."
        end
    end
  end

  class CityPageGenerator < Jekyll::Generator
    safe true

    def generate(site)
      if site.layouts.key? 'city_hub'
        # Alle physischen (nicht reinen Online-) Reviews nach Stadt gruppieren
        grouped = {}
        site.collections['reviews'].docs.each do |doc|
          next if doc.data['online'] == true

          city = doc.data.dig('location', 'city').to_s.strip
          next if city.empty? || city.downcase == 'online'

          grouped[city] ||= []
          grouped[city] << doc
        end

        # Für jede Stadt eine Seite bauen
        grouped.each do |city, city_docs|
          site.pages << CityPage.new(site, site.source, city, city_docs)
        end
      end
    end
  end

  # Hilfsfunktion für saubere URLs (Umlaute etc.)
  module Utils
    def self.slugify(text)
      text.to_s.downcase.strip.gsub(' ', '-').gsub(/[äöüß]/) do |match|
        case match
        when 'ä' then 'ae'
        when 'ö' then 'oe'
        when 'ü' then 'ue'
        when 'ß' then 'ss'
        end
      end.gsub(/[^a-z0-9\-]/, '')
    end
  end
end
