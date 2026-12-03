# Breakplan holidays

Official public holidays in Spain, as static JSON files. The Breakplan app fetches them whole, so nothing about the person using it is sent.

| File | What it holds |
|---|---|
| [es-2025.json](https://hermitcatstudio.github.io/breakplan-holidays/es-2025.json), [es-2026.json](https://hermitcatstudio.github.io/breakplan-holidays/es-2026.json), [es-2027.json](https://hermitcatstudio.github.io/breakplan-holidays/es-2027.json) | National and regional holidays of one year |
| [es-ct-town-holidays.json](https://hermitcatstudio.github.io/breakplan-holidays/es-ct-town-holidays.json) | Local holidays of Catalonia's towns, per year |

These files are a convenience copy. The official publications are the ones below.

## Sources and licences
- **National and regional holidays:** the yearly resolution of the Dirección General de Trabajo in the Boletín Oficial del Estado (BOE). Each file names its resolution in `source`. The days are typed from the BOE's annex; days that apply to only part of a region are left out.
- **Catalan towns:** Generalitat de Catalunya. Departament d'Empresa i Treball, [Calendari de festes locals a Catalunya](https://analisi.transparenciacatalunya.cat/d/b4eh-r8up) (dataset `b4eh-r8up`), under the Generalitat's open licence: reuse is allowed, citing the source and the date of its last update, without altering the content. The file's `updated` is the dataset's update date when the days last changed here. Only the format is changed and duplicate rows removed.

Neither body supports or endorses this repository or the app.

## How the town file is updated
The [Publish holiday lists](.github/workflows/publish.yml) workflow runs every day. It downloads the dataset, rebuilds the file with `scripts/build-town-data.swift`, and publishes it only if the days changed. A new year is added by itself once the Generalitat has published it. If the data is missing or looks wrong, the run fails and the published file stays as it was.

If the source really did remove a lot of data, check it by hand and edit `site/es-ct-town-holidays.json` in a commit.

## Each October: the BOE file
1. Wait for the BOE's "relación de fiestas laborales" for the next year (usually mid-October).
2. In the Breakplan app's repository, add the year to `scripts/holidays/build-national-data.swift`, run it, and check it with the app's tests, which compare it with a separate transcription.
3. Copy the new `es-<year>.json` here, into `site/`, and add it to the table above.
4. Push to `main`. The workflow checks the file and publishes it in a few minutes.
