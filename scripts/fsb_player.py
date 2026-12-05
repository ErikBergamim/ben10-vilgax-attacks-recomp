#!/usr/bin/env python3
"""Small GUI player for multi-sample FMOD FSB banks, backed by vgmstream."""

from __future__ import annotations

import re
import shutil
import subprocess
import threading
import tkinter as tk
from pathlib import Path
from tkinter import filedialog, messagebox, ttk


ROOT = Path(__file__).resolve().parent.parent
DEFAULT_BANK_DIR = ROOT / "private" / "global" / "snd_xbx"
RATE_OPTIONS = ("Native", "22050", "24000", "32000", "44100", "48000")


def command_path(name: str) -> str:
    path = shutil.which(name)
    if not path:
        raise RuntimeError(f"Could not find '{name}' on PATH.")
    return path


def probe_bank(path: Path) -> list[dict[str, object]]:
    """Enumerate samples using vgmstream's metadata-only mode."""
    cli = command_path("vgmstream-cli")
    first = subprocess.run([cli, "-m", "-s", "1", str(path)], capture_output=True,
                           text=True, timeout=20)
    output = first.stdout + first.stderr
    match = re.search(r"stream count:\s*(\d+)", output)
    if not match:
        raise RuntimeError(output.strip() or "vgmstream did not recognize this FSB.")
    count = int(match.group(1))
    entries = []
    for index in range(1, count + 1):
        proc = subprocess.run([cli, "-m", "-s", str(index), str(path)],
                              capture_output=True, text=True, timeout=20)
        text_out = proc.stdout + proc.stderr
        if proc.returncode:
            continue
        def value(pattern: str, default: str = "?") -> str:
            found = re.search(pattern, text_out, re.IGNORECASE)
            return found.group(1).strip() if found else default
        name = value(r"stream name:\s*(.+)", f"Sample {index}")
        rate = value(r"sample rate:\s*(\d+\s*Hz)")
        channels = value(r"channels:\s*(\d+)")
        duration = value(r"stream total samples:\s*\d+\s*\(([^)]+)\)")
        codec = value(r"encoding:\s*(.+)")
        entries.append({"bank": path, "index": index, "name": name,
                        "rate": rate, "channels": channels,
                        "duration": duration, "codec": codec})
    return entries


class FSBPlayer:
    def __init__(self, root: tk.Tk):
        self.root = root
        self.root.title("FSB Player — Ben 10 Recomp")
        self.root.geometry("980x620")
        self.processes: list[subprocess.Popen] = []
        self.entries: list[dict[str, object]] = []
        self.banks: list[Path] = []
        self.row_entries: list[dict[str, object]] = []
        self.rate = tk.StringVar(value="Native")
        self.loop = tk.BooleanVar(value=True)
        self.status = tk.StringVar(value="Ready")

        top = ttk.Frame(root, padding=8)
        top.pack(fill="x")
        ttk.Button(top, text="Open FSB…", command=self.open_bank).pack(side="left")
        ttk.Button(top, text="Load banks from game files", command=self.load_dump).pack(side="left", padx=6)
        ttk.Label(top, text="Test sample rate:").pack(side="left", padx=(18, 4))
        ttk.Combobox(top, textvariable=self.rate, values=RATE_OPTIONS,
                     width=10, state="readonly").pack(side="left")
        ttk.Checkbutton(top, text="Loop", variable=self.loop).pack(side="left", padx=10)
        ttk.Button(top, text="Play", command=self.play_selected).pack(side="right")
        ttk.Button(top, text="Stop", command=self.stop).pack(side="right", padx=6)

        body = ttk.Panedwindow(root, orient="horizontal")
        body.pack(fill="both", expand=True, padx=8, pady=(0, 8))
        bank_frame = ttk.LabelFrame(body, text="FSB banks", padding=6)
        sample_frame = ttk.LabelFrame(body, text="Samples in bank", padding=6)
        body.add(bank_frame, weight=1)
        body.add(sample_frame, weight=3)
        self.bank_list = tk.Listbox(bank_frame, exportselection=False)
        self.bank_list.pack(fill="both", expand=True)
        self.bank_list.bind("<<ListboxSelect>>", self.select_bank)

        columns = ("index", "name", "rate", "channels", "duration", "codec")
        self.table = ttk.Treeview(sample_frame, columns=columns, show="headings", selectmode="browse")
        for col, title, width in (("index", "#", 40), ("name", "Track", 300),
                                  ("rate", "Hz", 75), ("channels", "Channels", 65),
                                  ("duration", "Duration", 120), ("codec", "Codec", 160)):
            self.table.heading(col, text=title)
            self.table.column(col, width=width, anchor="w")
        self.table.pack(side="left", fill="both", expand=True)
        scroll = ttk.Scrollbar(sample_frame, orient="vertical", command=self.table.yview)
        scroll.pack(side="right", fill="y")
        self.table.configure(yscrollcommand=scroll.set)
        self.table.bind("<Double-1>", lambda _event: self.play_selected())
        ttk.Label(root, textvariable=self.status, anchor="w", padding=(10, 3)).pack(fill="x")
        self.load_dump()

    def add_banks(self, paths: list[Path]) -> None:
        existing = {p.resolve() for p in self.banks}
        for path in paths:
            resolved = path.resolve()
            if resolved not in existing and path.is_file():
                self.banks.append(path)
                self.bank_list.insert("end", str(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path))
                existing.add(resolved)

    def load_dump(self) -> None:
        paths = sorted(ROOT.glob("private/**/*.fsb"))
        self.add_banks(paths)
        if not paths:
            self.status.set("No FSB files found under private/; use Open FSB…")
            return
        try:
            index = next(i for i, p in enumerate(self.banks) if p.name.lower() == "mainmus.fsb")
        except StopIteration:
            index = 0
        self.bank_list.selection_clear(0, "end")
        self.bank_list.selection_set(index)
        self.bank_list.event_generate("<<ListboxSelect>>")

    def open_bank(self) -> None:
        name = filedialog.askopenfilename(title="Choose an FSB bank", initialdir=DEFAULT_BANK_DIR,
                                          filetypes=(("FMOD banks", "*.fsb"), ("All files", "*")))
        if name:
            path = Path(name)
            self.add_banks([path])
            index = next(i for i, p in enumerate(self.banks) if p.resolve() == path.resolve())
            self.bank_list.selection_clear(0, "end")
            self.bank_list.selection_set(index)
            self.bank_list.event_generate("<<ListboxSelect>>")

    def select_bank(self, _event=None) -> None:
        selected = self.bank_list.curselection()
        if not selected:
            return
        path = self.banks[selected[0]]
        self.status.set(f"Reading metadata: {path.name}…")
        self.table.delete(*self.table.get_children())
        self.row_entries = []
        threading.Thread(target=self._probe_async, args=(path,), daemon=True).start()

    def _probe_async(self, path: Path) -> None:
        try:
            entries = probe_bank(path)
            self.root.after(0, self._show_entries, path, entries)
        except Exception as exc:
            self.root.after(0, self._show_error, str(exc))

    def _show_entries(self, path: Path, entries: list[dict[str, object]]) -> None:
        selected = self.bank_list.curselection()
        if not selected or self.banks[selected[0]] != path:
            return
        self.row_entries = entries
        for entry in entries:
            self.table.insert("", "end", values=(entry["index"], entry["name"], entry["rate"],
                             entry["channels"], entry["duration"], entry["codec"]))
        if path.name.lower() == "mainmus.fsb":
            for row, entry in enumerate(entries):
                if "Ben10AF Main Title Music" in str(entry["name"]):
                    self.table.selection_set(self.table.get_children()[row])
                    self.table.focus(self.table.get_children()[row])
                    break
        self.status.set(f"{path.name}: {len(entries)} sample(s). Select a track and press Play.")

    def _show_error(self, message: str) -> None:
        self.status.set("Failed to read FSB bank")
        messagebox.showerror("FSB Player", message)

    def play_selected(self) -> None:
        selection = self.table.selection()
        if not selection:
            return
        row = self.table.index(selection[0])
        if row >= len(self.row_entries):
            return
        entry = self.row_entries[row]
        self.stop()
        cli = command_path("vgmstream-cli")
        ffplay = command_path("ffplay")
        source_args = [cli, "-p", "-s", str(entry["index"])]
        source_args += ["-c"] if self.loop.get() else ["-i"]
        source_args.append(str(entry["bank"]))
        try:
            source = subprocess.Popen(source_args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            self.processes = [source]
            stream = source.stdout
            rate = self.rate.get()
            if rate != "Native":
                ffmpeg = command_path("ffmpeg")
                convert = subprocess.Popen(
                    [ffmpeg, "-hide_banner", "-loglevel", "error", "-i", "pipe:0",
                     "-af", f"asetrate={rate},aresample=48000", "-f", "wav", "pipe:1"],
                    stdin=stream, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
                stream.close()
                self.processes.append(convert)
                stream = convert.stdout
            player = subprocess.Popen([ffplay, "-nodisp", "-autoexit", "-loglevel", "error",
                                       "-i", "pipe:0"], stdin=stream,
                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            stream.close()
            self.processes.append(player)
            self.status.set(f"Playing: {entry['name']} — original {entry['rate']}; test rate {rate} Hz")
            self.root.after(300, self.poll)
        except Exception as exc:
            self.stop()
            messagebox.showerror("Playback failed", str(exc))

    def poll(self) -> None:
        if not self.processes:
            return
        if all(proc.poll() is not None for proc in self.processes):
            self.processes = []
            self.status.set("Playback finished")
        else:
            self.root.after(300, self.poll)

    def stop(self) -> None:
        for proc in reversed(self.processes):
            if proc.poll() is None:
                proc.terminate()
        for proc in reversed(self.processes):
            try:
                proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                proc.kill()
        self.processes = []
        self.status.set("Stopped")


def main() -> None:
    root = tk.Tk()
    app = FSBPlayer(root)
    root.protocol("WM_DELETE_WINDOW", lambda: (app.stop(), root.destroy()))
    root.mainloop()


if __name__ == "__main__":
    main()
