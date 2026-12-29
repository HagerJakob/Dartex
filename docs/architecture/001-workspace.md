# ADR 001 · Ein Workspace, zwei Programme

Angenommen. C:\Dartex ist bereits die Projektwurzel. Ein zusätzlicher Ordner darts_app würde die VS-Code-Pfade verlängern. Ein Pub-Lockfile bestimmt die gemeinsame Auflösung. Die beiden Flutter-Projekte behalten ihre Plattformdateien und ihre eigenen Einstiegspunkte. Die lokalen Analyse-Dateien erben die Root-Regeln.

Beide Apps hängen von Design und Sync ab. Core, Storage, Sync und Test Utils kennen Models. Core bleibt reines Dart. Test Utils ist nur für Tests. Das Display darf Core auch künftig nicht importieren. App-spezifische Riverpod-Provider verbinden Implementierungen mit den Verträgen. GoRouter lebt pro ProviderScope. Das gemeinsame Welcome-Widget darf später durch unabhängige Screens ersetzt werden.

Neue Plattformen erhalten Adapter. Web-APIs gehören nicht in die Regeln. Ein späterer iPadOS-Runner benötigt macOS und Xcode. Kein nativer Code ist für den Webstart erforderlich.
