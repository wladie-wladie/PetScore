# PetScore

WoW Forever addon: rates hunter pets for tanking, damage, solo and PvP, compares them with your pet, and marks beasts that teach an ability you lack. `/petscore` opens the list.

## How the data stays current

| What | How | Who acts |
| --- | --- | --- |
| Beasts, speeds, abilities | `update-data.yml` rebuilds `Data.lua` twice a week and opens a pull request with a report | you merge it |
| New release | merging raises the version; `release.yml` tests, tags and uploads to CurseForge | nobody |
| Finds in the game | used at once; `/petscore export` gives text for `tools/update_data.py --observations file.txt` | players |
| Role values and weights | `Score.lua`, by hand after class changes | you |
| New game patch | raise `## Interface` in `PetScore.toc` after a check in the game | you |

`update_data.py` changes nothing if a source is no longer MIT, shrinks by more than 3 %, brings an unknown family or impossible values.

## One-time setup

1. Put this folder in a GitHub repository (branch `main`). In Settings > Actions > General allow Actions to create pull requests.
2. CurseForge project: 1902008, set as `X-Curse-Project-ID` in `PetScore.toc`.
3. Create a CurseForge API token and save it as the repository secret `CF_API_KEY`. Never put it in a file.

## By hand

    pip install -r tools/requirements.txt
    python tools/update_data.py --release
    python tools/test_addon.py
