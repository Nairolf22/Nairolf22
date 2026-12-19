---
layout: default
title: "Alle Escape Room Tests im Überblick"
description: "Das große Escape Room Archiv: Alle unabhängigen Tests, Wertungen und Erfahrungsberichte zu Indoor, Outdoor & Online Escape Games auf einen Blick."
permalink: /archiv/
last_modified_at: 2026-12-19
---

<style>
    /* Neuer Style für den geschlossenen Status auf Kacheln */
    .closed-stamp {
        background-color: #d32f2f;
        color: white;
        padding: 4px 10px;
        font-weight: bold;
        text-transform: uppercase;
        font-size: 0.82rem;
        letter-spacing: 1px;
        border: 1px solid rgba(255,255,255,0.35);
        border-radius: 3px;
    }

    .archive-header-bar {
        display: flex;
        justify-content: space-between;
        align-items: center;
        flex-wrap: wrap;
        gap: 1rem;
        border-bottom: 2px solid var(--rust-primary);
        padding-bottom: 1rem;
        margin-bottom: 1.5rem;
    }

    .sort-controls {
        display: flex;
        flex-wrap: wrap;
        gap: 0.75rem 1.25rem;
        align-items: center;
    }

    .sort-group {
        display: flex;
        align-items: center;
        flex-wrap: wrap;
        gap: 6px;
    }

    .sort-label {
        color: #bdbdbd;
        margin-right: 4px;
        text-transform: uppercase;
        font-size: 0.8rem;
        font-weight: bold;
    }

    @media (max-width: 640px) {
        .archive-header-bar {
            flex-direction: column;
            align-items: stretch;
        }
        .sort-controls {
            flex-direction: column;
            align-items: stretch;
            gap: 0.65rem;
        }
        .sort-group {
            justify-content: space-between;
        }
        .sort-group .btn-sort {
            flex: 1 1 auto;
            text-align: center;
            padding: 0.45rem 0.5rem;
            font-size: 0.8rem;
        }
    }
</style>

<div id="archive-top"></div>

<section class="archive-section">
    <div class="archive-header-bar">
        
        <h1 class="section-title" style="margin-bottom:0; border:none; padding:0;">
            <span style="border-bottom: 4px solid var(--rust-primary); padding-bottom: 2px;">FALL-ARCHIV</span>
        </h1>
        
        <div class="sort-controls">
            <div class="sort-group">
                <span class="sort-label">Sortieren:</span>
                <button type="button" class="btn-sort" data-sort="name" aria-pressed="false">Name</button>
                <button type="button" class="btn-sort" data-sort="provider" aria-pressed="false">Anbieter</button>
                <button type="button" class="btn-sort" data-sort="rating" aria-pressed="false">Bewertung</button>
            </div>
        </div>
    </div>

    <search class="filter-bar" aria-label="Akten nach Kategorie filtern">
        <button type="button" class="btn-filter active" id="filter-all" data-category="all" aria-pressed="true">Alle Akten</button>
        <button type="button" class="btn-filter" id="filter-indoor" data-category="indoor" aria-pressed="false">Indoor Escape Room</button>
        <button type="button" class="btn-filter" id="filter-outdoor" data-category="outdoor" aria-pressed="false">Outdoor Games</button>
        <button type="button" class="btn-filter" id="filter-online" data-category="online" aria-pressed="false">Online Escape</button>
    </search>

    <p id="archiveCountStatus" class="archive-status-bar" aria-live="polite"></p>

    <h2 class="visually-hidden">Alle getesteten Escape-Akten</h2>

    <div class="card-grid" id="roomGrid">
        {% for review in site.reviews %}
        
        {% assign calculated_avg = review | review_avg %}
        {% if review.online %}
            {% assign review_category = "online" %}
        {% elsif review.outdoor %}
            {% assign review_category = "outdoor" %}
        {% else %}
            {% assign review_category = "indoor" %}
        {% endif %}

        <a href="{{ review.url }}" class="room-card-link"
           data-title="{{ review.title | downcase }}"
           data-provider="{{ review.provider | downcase }}"
           data-category="{{ review_category }}"
           data-outdoor="{% if review.outdoor %}true{% else %}false{% endif %}"
           data-online="{% if review.online %}true{% else %}false{% endif %}"
           data-free-test="{% if review.free_test %}true{% else %}false{% endif %}"
           data-rating="{% if review.pending or review.planned %}-1{% else %}{{ calculated_avg }}{% endif %}">
            
            <article class="room-card {% if review.online %}online-card{% elsif review.outdoor %}outdoor-card{% endif %}">
                <div class="card-image-wrapper">
                    {% if review.thumbnail %}
                        {% assign img_src = review.thumbnail %}
                    {% elsif review.images.size > 0 %}
                        {% assign img_src = review.images[0] %}
                    {% else %}
                        {% assign img_src = "ui/no-signal.jpg" %}
                    {% endif %}

                    <img 
                        src="/assets/images/{{ img_src }}" 
                        alt="{{ review.title }} ({{ review.provider }}{% if review.online %}, Online{% elsif review.location.city %}, {{ review.location.city }}{% endif %}) – {% if review.online %}Online Escape{% elsif review.outdoor %}Outdoor Game{% else %}Escape Room{% endif %} Test" 
                        loading="lazy" 
                        width="400" 
                        height="200" 
                        style="object-fit: cover; {% if review.closed %}filter: grayscale(100%);{% endif %}"
                    >
                    
                    {% if review.closed %}
                        <div class="pending-overlay">
                            <span class="closed-stamp">AKTE GESCHLOSSEN</span>
                        </div>
                    {% endif %}

                    {% if review.planned %}
                        <div class="pending-overlay">
                            <span class="planned-stamp">EINSATZ GEPLANT</span>
                        </div>
                    {% elsif review.pending %}
                        <div class="pending-overlay">
                            <span class="pending-stamp">ERMITTLUNG LÄUFT</span>
                        </div>
                    
                    {% else %}
                        <div class="rating-badge">
                            ★ {{ calculated_avg | round: 1 }}
                        </div>
                    {% endif %}

                    {% if review.badge %}
                        <div class="card-badge-image-container">
                            <img src="/assets/images/{{ review.badge }}.webp" class="card-badge-img" alt="Auszeichnung: {{ review.badge }}" width="68" height="68" loading="lazy">
                        </div>
                    {% endif %}
                </div>

                <div class="card-content">
                    <div class="card-tags">
                        {% if review.online %}
                            <span class="room-type-tag type-online tag-compact">Online Escape</span>
                        {% elsif review.outdoor %}
                            <span class="room-type-tag type-outdoor tag-compact">Outdoor Game</span>
                        {% else %}
                            <span class="room-type-tag type-indoor tag-compact">Indoor Escape Room</span>
                        {% endif %}
                        {% if review.free_test %}
                            <span class="free-test-tag tag-compact">Kostenlos getestet</span>
                        {% endif %}
                    </div>
                    <h3>
                        {{ review.title }}
                        {% if review.closed %}
                            <span style="color: #d32f2f; font-size: 0.7em;">[INAKTIV]</span>
                        {% endif %}
                    </h3>
                    <p class="card-meta">
                        {{ review.provider }} | {% if review.online %}Online{% else %}{{ review.location.city }}{% endif %}
                    </p>
                    
                    {% if review.closed %}
                        <div style="margin: 10px 0; color: #e57373; font-size: 0.9rem; font-family: 'Courier New'; font-weight: bold;">
                            [NICHT MEHR BUCHBAR]
                        </div>
                    {% elsif review.planned %}
                        <div style="margin: 10px 0; color: #64b5f6; font-size: 0.9rem; font-family: 'Courier New'; font-weight: bold;">
                            [Termin: {{ review.visit_date | date: "%d.%m.%Y" }}]
                        </div>
                    {% elsif review.pending %}
                        <div style="margin: 10px 0; color: #aaa; font-size: 0.9rem; font-family: 'Courier New';">
                            [Daten werden noch ausgewertet...]
                        </div>
                    {% endif %}
                    
                    {% unless review.planned or review.pending %}
                        <div class="stars small" style="--score: {{ calculated_avg }};">★★★★★</div>
                    {% endunless %}
                    
                    <p class="card-summary">{{ review.summary | truncate: 100, "..." }}</p>
                </div>
            </article>
        </a>
        {% endfor %}
    </div>

    <div id="archiveEmptyState" class="archive-empty-state" hidden aria-live="polite">
        <p class="archive-empty-state-title">// Keine Akten in dieser Kategorie</p>
        <p class="archive-empty-state-text">Für diese Kategorie wurden bisher noch keine Testberichte archiviert. Schau bald wieder vorbei!</p>
    </div>

    <div id="archiveLoadMoreBar" class="archive-load-more-bar" hidden>
        <button type="button" id="btnLoadMore" class="btn-load-more">Weitere Akten anzeigen</button>
        <button type="button" id="btnShowAll" class="btn-load-more secondary">Alle anzeigen</button>
    </div>

    <div style="margin-top: 3rem; padding: 1.25rem; background: #181818; border: 1px solid #333; border-radius: 6px; text-align: center;">
        <h2 style="font-size: 0.95rem; text-transform: uppercase; letter-spacing: 1.5px; color: var(--concrete); margin: 0 0 0.85rem 0;">
            Kategorien &amp; Regionale Übersichten:
        </h2>
        <div class="home-region-pills" style="margin-top: 0;">
            <a href="/escape-rooms-nrw/" class="region-pill pill-accent">Escape Rooms NRW</a>
            <a href="/outdoor-escape-games/" class="region-pill pill-outdoor">Outdoor Games</a>
            <a href="/online-escape-rooms/" class="region-pill pill-online">Online Escapes</a>
        </div>
    </div>

    {% assign archive_cities = site.pages | where_exp: "item", "item.city" | where_exp: "item", "item.noindex != true" | sort: "city" %}
    {% if archive_cities.size > 0 %}
    <div style="margin-top: 1.5rem; padding: 1.25rem; background: #181818; border: 1px solid #333; border-radius: 6px; text-align: center;">
        <h2 style="font-size: 0.95rem; text-transform: uppercase; letter-spacing: 1.5px; color: var(--concrete); margin: 0 0 0.85rem 0;">
            <span aria-hidden="true">📍</span> Escape Rooms nach Stadt durchsuchen:
        </h2>
        <div style="display: flex; flex-wrap: wrap; justify-content: center; gap: 0.5rem;">
            {% for cpage in archive_cities %}
            <a href="{{ cpage.url }}" style="background: #242424; border: 1px solid #3f3f3f; color: #ffb74d; padding: 0.35rem 0.75rem; border-radius: 4px; font-size: 0.82rem; font-weight: bold;">
                {{ cpage.city }}
            </a>
            {% endfor %}
        </div>
    </div>
    {% endif %}

    <div style="margin-top: 2rem; text-align: center;">
        <a href="/" class="btn-back">← Zurück zur Startseite</a>
    </div>

</section>
