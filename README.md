# KJ converter

Fájlkonvertáló Windowsra. Behúzod a fájlokat, kiválasztod, mi legyen belőlük, és kész. Minden a saját gépeden történik, a fájlok nem kerülnek fel az internetre.

![KJ converter](docs/kepernyo.png)

## Letöltés

A telepítő a **Releases** oldalon van: `KJ-converter-telepito.exe` (64 bites Windows). Nincs digitálisan aláírva, ezért a Windows figyelmeztethet: További információ → Futtatás mindenképpen.

## Mit tud

| Miből | Mi lehet |
|---|---|
| Kép (PNG, JPG, HEIC, PSD, SVG…) | PNG, JPG, WEBP, AVIF, GIF, BMP, ICO, TIFF, SVG, PDF, DOCX, HTML, MP4, WEBM |
| Videó | MP4, WEBM, MKV, MOV, AVI, WMV, FLV, MPG, GIF, állókép, bármelyik hangformátum |
| Hang | MP3, WAV, OGG, OPUS, FLAC, M4A, AAC, WMA, AIFF, MP4 |
| PDF, DOCX, ODT, RTF, EPUB, PPTX, HTML, MD, TXT | PDF, DOCX, ODT, RTF, EPUB, HTML, MD, TXT, képek |
| XLSX, XLS, ODS, CSV, TSV, JSON, YAML, XML | egymás között, PDF, DOCX |
| SRT, VTT, ASS | egymás között és dokumentumba |
| ZIP, TAR, GZ | ZIP, TAR, TAR.GZ |

Ha a gépen van LibreOffice, a Word, Excel és PowerPoint fájlokból pontos tördelésű PDF készül, és a régi DOC és PPT is megnyitható.

## Fejlesztés

Node.js 22 kell hozzá, a telepítőhöz pedig [NSIS](https://nsis.sourceforge.io).

```
npm install
npm start        # indítás
npm run dist     # telepítő: dist/KJ-converter-telepito.exe
```

A GitHub Actions minden feltöltésnél elkészíti és kipróbálja a telepítőt. Új kiadás: a Releases oldalon hozz létre egyet új címkével (például `v1.0.1`), a telepítő pár perc múlva magától mellé kerül.

## Felhasznált programok

Electron, FFmpeg (GPL), pdf.js, pdfmake, pdf-lib, docx, mammoth, SheetJS, JSZip, marked, turndown, js-yaml, heic2any, UTIF, pako, ImageTracer, Archivo betűtípus (OFL). Mindegyikre a saját licence érvényes.
