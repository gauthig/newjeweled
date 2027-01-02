# Third-Party Notices and Asset Provenance

## Godot Engine (distributed inside the APKs)

The release and debug APKs include the Godot Engine runtime and its built-in default
font. Godot is licensed under the MIT License:

> Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
> Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this
> software and associated documentation files (the "Software"), to deal in the Software
> without restriction, including without limitation the rights to use, copy, modify,
> merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
> permit persons to whom the Software is furnished to do so, subject to the following
> conditions:
>
> The above copyright notice and this permission notice shall be included in all copies
> or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
> INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
> PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
> HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF
> CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE
> OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

The engine bundles further third-party libraries (including its fonts) under their own
licenses. The full list is in Godot's
[COPYRIGHT.txt](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt).

## Project assets

No third-party art, audio, fonts or Godot addons are included in this repository.

| Assets | Origin |
| --- | --- |
| `assets/audio/**` (24 WAV files) | Synthesized by `tools/generate_audio.py` |
| `assets/images/gems/**` | Rendered by `tools/generate_gems.py` |
| `assets/images/fx/**` | Made for this project; the generator script is not in the repository |
| `assets/images/bg_*.png`, `app_icon.png`, `icon_*.png`, `menu_emblem.png` | AI image generation (tool not recorded) |

Copyright protection for AI-generated images may be limited. The MIT grant in
[LICENSE](LICENSE) covers whatever rights the author holds in them.

## Build-time tools (not distributed)

The asset generators use [NumPy](https://numpy.org/) (BSD-3-Clause) and
[Pillow](https://python-pillow.org/) (MIT-CMU).

## Trademarks

Samsung and Galaxy Z Fold are trademarks of Samsung Electronics. Android is a trademark
of Google LLC. This project is not affiliated with or endorsed by either company.
