# Brass, jade and the last light of the market

The stalls face the long edge of the arena. The roofline, food carts and steam carry most of the detail. Crossing the middle should feel like stepping out of a crowded street onto a clear stage. Follow the brass meridian back to the centre. Its inlaid dial turns into a second sun during the eclipse.

## From paintings to moving parts

| Study · AI illustration | In the build |
| --- | --- |
| [Lantern wharf](concepts/a-wharf.png) and [orbital promenade](concepts/b-orbit.png) | The wharf won. Warm shop windows break up a long jade roof. Two moon gates frame the stalls. The promenade stayed on paper. |
| [Moon gate](concepts/gate.png) and [brass inlay](concepts/gold.png) | The title uses a close camera in the arena. Gears counter-rotate around a pixel moon. The lacquer shader and floor details run in 3D. |
| [Six trajectories](concepts/volley.png) | The [engine range](combat/salvo-danger.webp) fires at six assigned targets. The arc forks, the fan sends out staggered gold quills, the returning blade has a single leading edge. |
| [Eclipse](concepts/eclipse.png) | The Golden Crow folds its halo away from the pilot. The sky and floor change with its three phases. [Stage three](combat/solar-3.webp) shows the warning geometry in a posed scene. |

The comparison frames in [combat](combat) are deliberately staged in Godot. The campaign screenshots, loop and recording on the project page use an automated player at the normal shops. The [marketing illustration](../media/cover.png) and the six paintings above were produced for this project with image generation. [Prompts and references](concepts/prompts.json) include the directions that were set aside. No concept frame is substituted for a shot in the recording.

## Visual and audio sources

* The models, animations, arena geometry, attack markers and shaders live in [game/art](../../game/art). The portraits are rendered from the project's models. The twelve module illustrations use the same voxel construction. The title mark, merchant, sign, card surround, main button surface and static night backdrop are generated image layers retained from earlier builds. Live labels and prices are drawn by the game.
* The four music loops and source material for the earlier combat cues were made for this project with a sound generation tool. The release uses edited Ogg Vorbis music and 16-bit WAV effects. The nine interface cues are shaped by [ui_sounds.gd](../../tools/ui_sounds.gd). Thirteen additional mechanical and combat layers use oscillators and filtered noise in [d_fx_sounds.py](../../tools/d_fx_sounds.py). The complete runtime audio is in [game/audio](../../game/audio). The optional historical sound-design script needs the original dry session. Private working recordings and generation session data are outside the repository.
* There are no bundled font files. The interface requests installed Chinese fonts and uses system fallbacks for numerals. No art, music or executable material from the games discussed below is shipped.
* The project owner's terms are in [LICENSE](../../LICENSE). [Godot's distribution guidance](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) informed the inclusion of GODOT-NOTICES.txt. [The notices exporter](../../tools/notices.gd) reads the engine license, third-party credits and license texts directly from the matching official editor. Generated content was reviewed against the available [terms of use](https://openai.com/policies/terms-of-use/) and [service terms](https://openai.com/policies/service-terms/). These records describe provenance. They do not establish exclusivity or clearance for third-party reuse.

## Design references

The [Hades development notes](https://www.supergiantgames.com/blog/hades-the-nighty-night-update-patch-notes/) prompted a pass on the direction of individual impacts and the readability of rapid fire. The [Ratchet & Clank weapon discussion](https://blog.playstation.com/?p=340131) prompted a different question for each gun. Can you recognise it in a crowd by both the path it draws and its sound? Here the bright centre stays brief, the tail describes the trajectory, and the warning sound has a reserved voice. The [first](combat/discharge-first.webp) and [second](combat/discharge.webp) engine studies show this iteration.

The layout of the repository page draws on the owner's [Mythborne](https://github.com/seiya058904/Mythborne) for its full-width images, [Pixel War Simulator](https://github.com/seiya058904/pixel-war-simulator) for its immediate download path and [Voxel Wonderguard](https://github.com/seiya058904/voxel-wonderguard) for its short opening instructions. A campaign loop and paired views of decisions between waves carry the story here.
