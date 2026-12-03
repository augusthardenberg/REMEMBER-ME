# Renders small pixel-art icons as inline SVG.
# Each icon is drawn as ASCII art:
#   "X" = main color (follows the link color via currentColor)
#   "o" = accent color (set with the --pixel-accent CSS variable)
#   "." = empty
module PixelIconHelper
  PIXEL_ICONS = {
    logo: %w[
      .XXX...XXX.
      XXoXX.XXXXX
      XoXXXXXXXXX
      XXXXXXXXXXX
      XXXXXXXXXXX
      .XXXXXXXXX.
      ..XXXXXXX..
      ...XXXXX...
      ....XXX....
      .....X.....
    ],
    memories: %w[
      XXXXXXXXXXXX
      X..........X
      X.......oo.X
      X.......oo.X
      X...X......X
      X..XXX..X..X
      X.XXXXXXXX.X
      X..........X
      X..........X
      XXXXXXXXXXXX
    ],
    profile: %w[
      ....XXXX....
      ...XXXXXX...
      ...XXXXXX...
      ...XXXXXX...
      ....XXXX....
      ............
      ..XXXXXXXX..
      .XXXXXXXXXX.
      .XXXXXXXXXX.
      .XXXXXXXXXX.
    ],
    chat: %w[
      .XXXXXXXXXXXX.
      XXXXXXXXXXXXXX
      XX..........XX
      XX.oo.oo.oo.XX
      XX.oo.oo.oo.XX
      XX..........XX
      XXXXXXXXXXXXXX
      .XXXXXXXXXXXX.
      ..XXX.........
      ..XX..........
      ..X...........
    ]
  }.freeze

  def pixel_icon(name, css_class: "pixel-icon")
    rows = PIXEL_ICONS.fetch(name.to_sym)
    width = rows.first.length
    height = rows.length

    pixels = rows.each_with_index.flat_map do |row, y|
      row.chars.each_with_index.filter_map do |char, x|
        next if char == "."

        fill = char == "o" ? "var(--pixel-accent, currentColor)" : "currentColor"
        %(<rect x="#{x}" y="#{y}" width="1" height="1" fill="#{fill}"/>)
      end
    end

    %(<svg class="#{css_class}" viewBox="0 0 #{width} #{height}" shape-rendering="crispEdges" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">#{pixels.join}</svg>).html_safe
  end
end
