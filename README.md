# Downloads: the fork's installer

Not tried on a Windows PC by a person yet. It goes on top of sylvester's
[VICEHUSTLING 1.7.1](https://github.com/Sylvester404/VICEHUSTLING/releases), which has to be installed first.

| Download | What you get |
|---|---|
| [VICEHUSTLING-fork-installer.zip](https://github.com/raiden0488/VICEHUSTLING_Uprades/raw/downloads/VICEHUSTLING-fork-installer.zip) (7 MB) | The fork. Robbers' and customers' lines are shown as subtitles |
| [VICEHUSTLING-fork-installer-voices.zip](https://github.com/raiden0488/VICEHUSTLING_Uprades/raw/downloads/VICEHUSTLING-fork-installer-voices.zip) (57 MB) | The same, and it asks "Install the voices too?" |

Unpack the zip, close the game, double-click `Install-Fork.bat`. It checks that 1.7.1 is there, keeps a copy of
every file it replaces, and `Uninstall-Fork.bat` puts everything back. Saves are not touched. More in the
`README.txt` inside the zip.

Made from the branch `feature/fork-installer` with `fork-installer/build.py`.
