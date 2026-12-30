# KJ converter

A file converter for Windows. Drop your files in, pick what they should become, done. Everything runs on your own computer; your files are never uploaded. The app only goes online to look for updates, and once to fetch the library for GTA V files.

![KJ converter](docs/screenshot.png)

## Download

Get `KJ-converter-setup.exe` (64-bit Windows) from the [latest release](https://github.com/lacikj1026/kj-converter/releases/latest). It is not code signed, so Windows may show a warning: More info → Run anyway.

When a new version is out, an Update button appears in the app. You can also run any setup file again, even an old one: it finds the latest version on GitHub and can update, reinstall or uninstall.

![KJ converter setup](docs/setup.png)

Converted files are saved to `Desktop\KJ converter`, or to any folder you choose. Existing files are never overwritten.

## What it converts

| From | To |
|---|---|
| Images (PNG, JPG, HEIC, PSD, SVG…) | PNG, JPG, WEBP, AVIF, GIF, BMP, ICO, TIFF, SVG, PDF, DOCX, HTML, MP4, WEBM |
| Video | MP4, WEBM, MKV, MOV, AVI, WMV, FLV, MPG, GIF, still image, any audio format below |
| Audio | MP3, WAV, OGG, OPUS, FLAC, M4A, AAC, WMA, AIFF, MP4 |
| PDF, DOCX, ODT, RTF, EPUB, PPTX, HTML, MD, TXT | PDF, DOCX, ODT, RTF, EPUB, HTML, MD, TXT, images |
| XLSX, XLS, ODS, CSV, TSV, JSON, YAML, XML | each other, plus PDF and DOCX |
| SRT, VTT, ASS | each other, plus documents |
| GTA V / FiveM: YTD, YFT, YDD, YDR and their XML | binary to XML and back, YFT/YDD/YDR to YDD or YDR, embedded textures to YTD, PNG or DDS |
| ZIP, TAR, GZ | ZIP, TAR, TAR.GZ |

It can also merge several images and PDFs into one PDF. If LibreOffice is installed, Word, Excel and PowerPoint files keep their layout in PDF, and old DOC and PPT files open too.

## Development

You need Node.js 22, and [NSIS](https://nsis.sourceforge.io) to build the installer.

```
npm install
npm start        # run the app
npm run dist     # build dist/KJ-converter-setup.exe
npm run test:win # test the built app
```

GitHub Actions builds the installer, then tests both the app and the installer on Windows on every push. To release a new version, open [Actions > Release](https://github.com/lacikj1026/kj-converter/actions/workflows/release.yml) and choose Run workflow; the release is published with the installer already attached.

## Built with

Electron, FFmpeg (GPL), pdf.js, pdfmake, pdf-lib, docx, mammoth, SheetJS, JSZip, marked, turndown, js-yaml, heic2any, UTIF, pako, CodeWalker.Core by dexyfex (downloaded from nuget.org on first use, not included), ImageTracer and the Geist Mono typeface (OFL). Each is covered by its own license.
