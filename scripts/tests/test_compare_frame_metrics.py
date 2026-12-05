import csv
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from compare_frame_metrics import summarize


class CompareFrameMetricsTests(unittest.TestCase):
    def test_summarize_reports_relative_stutters_and_maximum(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            path = Path(temporary_directory) / "capture.csv"
            with path.open("w", newline="", encoding="utf-8") as stream:
                writer = csv.writer(stream)
                writer.writerow(("frame", "monotonic_ns", "frame_time_us"))
                for frame, frame_time in enumerate((0, 8000, 6000, 16000, 6000)):
                    writer.writerow((frame, frame * 1_000_000, frame_time))

            summary = summarize(path)

        self.assertEqual(summary["slow_frames"], 1)
        self.assertEqual(summary["slow_frame_rate_pct"], 25)
        self.assertEqual(summary["max_ms"], 16)


if __name__ == "__main__":
    unittest.main()
