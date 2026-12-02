![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# PILIPINAS text: micro tile

The word PILIPINAS in green 7-segment letters on a VGA monitor, for the **GF180MCU micro tile** (clk, rst_n, 8 inputs, 8 outputs).
This is the text half of the 1x2 "PILIPINAS waving" design: the letters light up one at a time (one every 8 frames) and then the
whole word stays lit. The flag is the other half (a separate micro tile). Discord: `alexandercoabad_25756`.

Link to VGA Playground: https://vga-playground.com/?repo=https://github.com/alexandercoabad/PILIPINAS_micro

- [Datasheet](docs/info.md), `src/project.v` (one file, `tt_um_alexandercoabad_pilipinas_micro`)
- `ui[0]` = 1 shows the whole word at once; outputs use the Tiny VGA PMOD pin order
- `test/`: `make -B` checks VGA timing and every pixel of a frame, and the letter stages, against a Python model
- Estimated size: about 4,500 um2 of standard cells (yosys estimate scaled from the flag tile, which is about 25 % larger), against a micro tile of 151 x 67 um (10,076 um2 die). The estimate is rough: check the utilisation in the GDS action summary.

![PILIPINAS](docs/pilipinas_preview.png)

Link to 3D viewer: https://gds-viewer.tinytapeout.com/?model=https://alexandercoabad.github.io/PILIPINAS_micro/tinytapeout.oas&pdk=gf180mcuD
<img width="2764" height="1264" alt="image" src="https://github.com/user-attachments/assets/ab5425a7-416e-4190-b6e6-41a02df4fac0" />


## What is Tiny Tapeout?

Tiny Tapeout is an educational project that aims to make it easier and cheaper than ever to get your digital and analog designs manufactured on a real chip.

To learn more and get started, visit https://tinytapeout.com.

## Set up your Verilog project

1. Add your Verilog files to the `src` folder.
2. Edit the [info.yaml](info.yaml) and update information about your project, paying special attention to the `source_files` and `top_module` properties. If you are upgrading an existing Tiny Tapeout project, check out our [online info.yaml migration tool](https://tinytapeout.github.io/tt-yaml-upgrade-tool/).
3. Edit [docs/info.md](docs/info.md) and add a description of your project.
4. Adapt the testbench to your design. See [test/README.md](test/README.md) for more information.

The GitHub action will automatically build the ASIC files using [LibreLane](https://www.zerotoasiccourse.com/terminology/librelane/).

## Enable GitHub actions to build the results page

- [Enabling GitHub Pages](https://tinytapeout.com/faq/#my-github-action-is-failing-on-the-pages-part)

## Resources

- [FAQ](https://tinytapeout.com/faq/)
- [Digital design lessons](https://tinytapeout.com/digital_design/)
- [Learn how semiconductors work](https://tinytapeout.com/siliwiz/)
- [Join the community](https://tinytapeout.com/discord)
- [Build your design locally](https://www.tinytapeout.com/guides/local-hardening/)

## What next?

- [Submit your design to the next shuttle](https://app.tinytapeout.com/).
- Edit [this README](README.md) and explain your design, how it works, and how to test it.
- Share your project on your social network of choice:
  - LinkedIn [#tinytapeout](https://www.linkedin.com/search/results/content/?keywords=%23tinytapeout) [@TinyTapeout](https://www.linkedin.com/company/100708654/)
  - Mastodon [#tinytapeout](https://chaos.social/tags/tinytapeout) [@matthewvenn](https://chaos.social/@matthewvenn)
  - X (formerly Twitter) [#tinytapeout](https://twitter.com/hashtag/tinytapeout) [@tinytapeout](https://twitter.com/tinytapeout)
  - Bluesky [@tinytapeout.com](https://bsky.app/profile/tinytapeout.com)
