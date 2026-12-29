#!/usr/bin/env python3
"""Tworzy Widget/Generated.swift: WidgetKit wymaga osobnego typu na każdy widżet."""
import pathlib, sys
n = int(sys.argv[1])
out = ["// Plik generowany: tools/generate.py. Nie edytuj ręcznie.", "import SwiftUI", "import WidgetKit", ""]
out += [f"enum S{i}: Slot {{ static let index = {i} }}" for i in range(n)]
items = ["SpotifyWidget()", "SpotifyCoverWidget()"] + [f"CatalogWidget<S{i}>()" for i in range(n)]
level = 0
while len(items) > 10:
    names = []
    for j in range(0, len(items), 10):
        name = f"Group{level}_{j // 10}"
        out += ["", f"struct {name}: WidgetBundle {{", "    var body: some Widget {"] + [f"        {x}" for x in items[j:j+10]] + ["    }", "}"]
        names.append(f"{name}().body")
    items, level = names, level + 1
out += ["", "@main", "struct KafelkiWidgets: WidgetBundle {", "    var body: some Widget {"] + [f"        {x}" for x in items] + ["    }", "}", ""]
pathlib.Path(__file__).parent.parent.joinpath("Widget/Generated.swift").write_text("\n".join(out))
