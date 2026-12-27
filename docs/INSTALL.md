# Install TAPE Circuit Lab

[Italiano](INSTALL.it.md)

| Your computer | Can it run version 1.1? |
|---|---|
| Mac with Apple Silicon (M1 or later), macOS 14 or later | Yes |
| Mac with an Intel processor | No |
| Windows | [Not yet](#windows) |

On a Mac, the Apple menu → **About This Mac** shows the chip and the macOS version. The app was tested on macOS 27 only.

## Mac

You need about 200 MB for the app, plus the space of the two programs below.

### 1. Install Python 3.13 and ngspice

The app uses them to compute, and does not contain them. The simplest way is [Homebrew](https://brew.sh): install it
by following its page, then open **Terminal** and run

```bash
brew install python@3.13 ngspice
```

Check that both answer:

```bash
/opt/homebrew/bin/python3.13 --version
```

```bash
/opt/homebrew/bin/ngspice --version
```

Python must be 3.13: another version does not work. ngspice was tested in version 47.

### 2. Download the app

1. Open the [latest release](../../../releases/latest). If GitHub answers *404*, sign in with an account that can see this repository.
2. Under **Assets**, download the file whose name ends in `macOS-arm64.zip`. **Source code** is not the app.
3. Double-click the zip, then move **TAPE Circuit Lab** to **Applications**.

### 3. Open it the first time

The app is not notarized by Apple, so macOS may block it.

1. Double-click the app. If a warning appears, close it without moving the app to the Trash.
2. Open **System Settings → Privacy & Security** and scroll to the message about TAPE Circuit Lab.
3. Press **Open Anyway** and confirm. This is needed only once.

Do this only for a copy downloaded from this repository.

### 4. Check that it works

1. Choose **Examples → RC low-pass filter**.
2. Press **AC**: a curve that falls towards high frequencies appears.
3. Press **Tutorial** for a guided start. **Language** switches between English and Italian.

### If something goes wrong

| What you see | What to do |
|---|---|
| *TAPE Circuit Lab could not start* | Python 3.13 or ngspice is missing: repeat step 1 |
| The app opens but no analysis works | Check that ngspice answers in Terminal |
| ngspice is installed elsewhere | The app looks in `/opt/homebrew/bin`; Homebrew puts it there |
| *Python 3.13 was not found* | `brew install python@3.13`, also when another Python is present |

### Update and remove

- **Update:** quit the app and replace it with the new one. Projects are not inside the app.
- **Your data:** `~/Library/Application Support/TAPE Circuit Lab`. Copy that folder to keep a backup.
- **Remove:** move the app to the Trash. Delete the data folder only if you no longer want your projects.

## Windows

**There is no Windows version yet, so there is nothing to install.** The zip of the release contains a Mac app and does
not open on Windows. The `frontend/windows` folder is the empty Flutter template, not a working program.

What you can do today:

- use a Mac with Apple Silicon and follow the steps above;
- read the [user guide](USER_MANUAL.md) to see what the program does;
- open the circuits in [`examples/teaching`](../examples/teaching), which are plain JSON files.

What a Windows version still needs: a launcher in place of the macOS one, the Windows packages of the Python libraries,
the Flutter editor built and adapted for Windows, and the whole test suite passed there. This guide will gain its steps
when that exists.

## Build from source

See [Getting started](../README.md#build-from-source) in the README.
