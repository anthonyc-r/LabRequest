module ApplicationHelper
  def icon(name, css: nil)
    paths = {
      flask: '<path d="M9 3h6M10 3v6L4 19a1.3 1.3 0 0 0 1.2 2h13.6a1.3 1.3 0 0 0 1.2-2L14 9V3M7.5 15h9"/>',
      grid: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
      calendar: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4M8 3v4M3 11h18M8 15h2M14 15h2M8 18h2"/>',
      clipboard: '<rect x="5" y="5" width="14" height="16" rx="2"/><rect x="9" y="3" width="6" height="4" rx="1"/><path d="M9 12h6M9 16h4"/>',
      box: '<path d="m12 3 9 5v9l-9 5-9-5V8l9-5Zm0 9 9-4M12 12 3 8m9 4v10M7.5 5.5l9 5"/>',
      users: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m20 0v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/><circle cx="9" cy="7" r="4"/>',
      clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
      check: '<path d="m5 12 4 4L19 6"/>',
      arrow: '<path d="M5 12h14m-5-5 5 5-5 5"/>',
      plus: '<path d="M12 5v14M5 12h14"/>',
      chevron: '<path d="m9 5 7 7-7 7"/>',
      search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5"/>',
      pin: '<path d="M20 10c0 6-8 11-8 11S4 16 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/>',
      logout: '<path d="M9 3H4v18h5m5-14 5 5-5 5m-6-5h11"/>',
      book: '<path d="M12 5C8 2 3 3 3 3v16s5-1 9 2c4-3 9-2 9-2V3s-5-1-9 2Zm0 0v16"/>',
      info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7v.1"/>',
      leaf: '<path d="M20 3C5 2 1 13 7 18s15-1 13-15ZM4 21 15 10"/>',
      bolt: '<path d="m13 2-9 12h7l-1 8 10-13h-8l1-7Z"/>',
      edit: '<path d="m16 3 5 5-12 12-6 1 1-6L16 3ZM13 6l5 5"/>',
      warning: '<path d="m12 3 10 18H2L12 3Zm0 6v5m0 3v.1"/>'
    }
    tag.svg(paths.fetch(name.to_sym, paths[:flask]).html_safe, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", 'stroke-width': 1.7, 'stroke-linecap': "round", 'stroke-linejoin': "round", class: [ "icon", css ].compact.join(" "), 'aria-hidden': true)
  end

  def initials(name)
    name.to_s.split.map(&:first).first(2).join.upcase
  end

  def status_badge(status)
    tag.span(class: "badge #{status}") { tag.span("", class: "status-dot") + status.titleize }
  end

  def category_icon(category)
    { "Biology" => :leaf, "Physics" => :bolt, "Chemistry" => :flask }.fetch(category, :box)
  end

  def nav_link(label, path, symbol, active:)
    link_to path, class: "nav-link #{'active' if active}" do
      icon(symbol) + tag.span(label) + (active ? tag.span("", class: "nav-dot") : "".html_safe)
    end
  end

  def lesson_time(request)
    "#{request.starts_at.strftime('%H:%M')} – #{request.ends_at.strftime('%H:%M')}"
  end
end
