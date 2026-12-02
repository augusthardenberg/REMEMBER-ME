# Pixel-art badges, drawn as ASCII art like the navbar icons in PixelIconHelper,
# but with a small multi-colour palette:
#   "o" = outline   "a" = brand accent   "s" = soft highlight
#   "y" = gold      "g" = leaf green     "w" = white shine   "." = empty
# A badge picks its sprite with custom_fields: { sprite: :name } in config/initializers/merit.rb.
# Badges without a sprite fall back to :medal.
module BadgesHelper
  BADGE_SPRITES = {
    hello: %w[
      ............
      .oooooooooo.
      owwwwwwwwwwo
      owawawwawwwo
      owawawwawwwo
      owaaawwawwwo
      owawawwawwwo
      owawawwawwwo
      owwwwwwwwwwo
      .oowooooooo.
      ..owo.......
      ..oo........
    ],
    camera: %w[
      ............
      ............
      ..oooo......
      oooooooooooo
      oaaaaaaaayyo
      oaaooooooaao
      oaaowsssoaao
      oaaossssoaao
      oaaossssoaao
      oaaooooooaao
      oaaaaaaaaaao
      oooooooooooo
    ],
    star: %w[
      .....oo.....
      ....oaao....
      ....oaao....
      oooooaaooooo
      oaaasaaaaaao
      .oaaaaaaaao.
      ..oaaaaaao..
      ..oaaaaaao..
      .oaaaooaaao.
      .oaao..oaao.
      oaoo....ooao
      oo........oo
    ],
    flame: %w[
      ......o.....
      .....oao....
      .....oaao...
      ..o.oaaaao..
      ..ooaaaaaao.
      .oaaaayaaao.
      .oaaayyyaao.
      .oaayyyyyao.
      .oaayywyyao.
      ..oayyyyao..
      ...oaaaao...
      ....oooo....
    ],
    crown: %w[
      ............
      ............
      o....oo....o
      oo..oyyo..oo
      oyo.oyyo.oyo
      oyyooyyooyyo
      oyyyyyyyyyyo
      oyyyyaayyyyo
      oyyyyyyyyyyo
      oooooooooooo
      ............
      ............
    ],
    sprout: %w[
      ............
      .ooo....ooo.
      oggo....oggo
      ogggo..ogggo
      .ogggoogggo.
      ..oooggooo..
      ....oggo....
      .oooooooooo.
      .oaaaaaaaao.
      ..oaaaaaao..
      ..oaaaaaao..
      ...oooooo...
    ],
    butterfly: %w[
      ....o..o....
      .oo..oo..oo.
      oaao.oo.oaao
      oaaaooooaaao
      oasaaooaasao
      oaaaaooaaaao
      .oaaaooaaao.
      .oyyooooyyo.
      oyyyyooyyyyo
      oyyyooooyyyo
      .ooo.oo.ooo.
      ............
    ],
    hearts: %w[
      ............
      .oo.oo......
      oasoaao.....
      oaaaaao.....
      .oaaao......
      ..oao.oo.oo.
      ...o.oysoyyo
      .....oyyyyyo
      ......oyyyo.
      .......oyo..
      ........o...
      ............
    ],
    bolt: %w[
      .....ooooo..
      ....owyyyo..
      ...oyyyyo...
      ..oyyyyo....
      .oyyyyyoooo.
      .ooooyyyyyo.
      ....oyyyyo..
      ...oyyyyo...
      ...oyyyo....
      ..oyyyo.....
      ..oyyo......
      ..ooo.......
    ],
    calendar: %w[
      ...o....o...
      ..oso..oso..
      oooooooooooo
      oaaaaaaaaaao
      oaaaaaaaaaao
      oooooooooooo
      owwwwwwwwwwo
      owaawaawaawo
      owwwwwwwwwwo
      owaawaawyywo
      owwwwwwwwwwo
      oooooooooooo
    ],
    medal: %w[
      ..oo....oo..
      ..oao..oao..
      ...oaooao...
      ....oaao....
      ...oooooo...
      ..oyyyyyyo..
      .oyywyyyyyo.
      .oyyyyyyyyo.
      .oyyyyyyyyo.
      .oyyyyyyyyo.
      ..oyyyyyyo..
      ...oooooo...
    ]
  }.freeze

  # Colours come from CSS variables so the locked state and theme can restyle them
  BADGE_PALETTE = {
    "o" => "var(--px-outline)",
    "a" => "var(--px-accent)",
    "s" => "var(--px-soft)",
    "y" => "var(--px-gold)",
    "g" => "var(--px-leaf)",
    "w" => "var(--px-shine)"
  }.freeze

  def badge_sprite(badge)
    key = badge.custom_fields.to_h[:sprite] || :medal
    rows = BADGE_SPRITES.fetch(key.to_sym) { BADGE_SPRITES[:medal] }

    # One <rect> per run of same-coloured pixels keeps the SVG small
    rects = rows.each_with_index.flat_map do |row, y|
      row.chars.each_with_index.chunk_while { |(a, _), (b, _)| a == b }.filter_map do |run|
        char, x = run.first
        next if char == "."

        %(<rect x="#{x}" y="#{y}" width="#{run.size}" height="1" fill="#{BADGE_PALETTE.fetch(char)}"/>)
      end
    end

    %(<svg class="rm-trophy__sprite" viewBox="0 0 #{rows.first.length} #{rows.length}" shape-rendering="crispEdges" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">#{rects.join}</svg>).html_safe
  end

  # One entry per badge name: the highest level the user has earned,
  # or the lowest level (shown locked) if they haven't earned any yet.
  def badge_shelf(user)
    earned_ids = user.badges.map(&:id)

    Merit::Badge.all.sort_by(&:id).group_by(&:name).map do |_name, levels|
      levels = levels.sort_by { |b| b.level.to_i }
      best = levels.reverse.find { |b| earned_ids.include?(b.id) }
      [best || levels.first, best.present?]
    end
  end
end
