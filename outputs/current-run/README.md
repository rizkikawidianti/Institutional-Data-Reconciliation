# Current synthetic run

These exports come from the supplied CSVs and an isolated MySQL 8.0.45 run on 2026-12-12 (`utf8mb4_0900_ai_ci`, strict SQL mode). They are separate from the historical files stored in outputs/historical/. `initial-01` was the initial run; `revalidation-unchanged` reran the unchanged inputs under a separate ID. The comparison file records both runs, while the findings and history exports contain only the initial run.

The initial run generated 62 employee findings, 37 city reconciliation findings, 5 mapping findings, and 104 pending history entries. The summary has eight reporting periods. No resolution or correction was fabricated. All new findings are pending, so provisional unresolved rates equal initial affected rates; definitive rates and target outcomes are SQL NULL. In these CSV exports, the literal text `NULL` represents SQL NULL. Timestamps are from the test server session and are not external confirmation times.

An unchanged revalidation preserved the initial exports; rollback-only fixture checks left no test findings. Source-row IDs are reproducible for the same ordered CSV loaded into an empty table, not for reordered inputs. See the [technical reference](../../docs/technical-reference.md) and [manual guide](../../docs/manual-verification.md) before using these results.
