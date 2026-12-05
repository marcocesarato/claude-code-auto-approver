# Changelog

## Unreleased

- **Keep the screen on**, in Settings, holds the display on while auto-approve is on, as a call
  does, so the screen does not lock on its own.
- On Windows, the PC no longer idle-sleeps while auto-approve is on, and **Keep the screen on**
  is in the tray menu.
- The woodpecker flies onto the Status page when it opens, and when auto-approve pauses or
  resumes it flies off and into the new scene. With Reduce Motion it stays put.

## 1.1.1

- While auto-approve is paused, the Status page says the prompts wait for you, instead of
  saying they are accepted.

## 1.1.0

- The menu has a **GitHub** item that opens the project's page.
- A window, opened at launch, from the Dock and from **Open window…** in the menu:
  **Status** (state, pause, today's count), **Activity** (each approval with its chat and
  request), **Chats** (skip a chat with a switch) and **Settings** (open at login, the
  buttons to press, the log). Closing it keeps the app in the menu bar.
- The Status page shows the woodpecker flying at a big **Y** key and pressing it while
  auto-approve runs, and pecking a twig in a wood while it is paused. The animation stops while
  the window is hidden.
- The sidebar keeps its narrowest width and marks the open page as the App Store does.
- The log records the chat and the request of each approval.
- The menu bar icon starts next to the clock, so a notch no longer hides it.

## 1.0.1

- New app icon: a woodpecker, made in Icon Composer, so macOS 26 shows it in Liquid Glass.
  The README banner shows it too.

## 1.0.0

First release as **Claude Code - Auto Approver**.

- Presses **Allow once** in the Claude desktop app, in its window and on its notification
  banners, through Accessibility. Never **Always allow**.
- Recognises the button in every language the Claude app speaks; the app's own interface
  is in English, Italian, German, Spanish, French, Portuguese and Japanese.
- Labels to press can be replaced in `labels.txt` without a restart.
- Pauses for 5 min to 6 h, or until resumed, from the menu bar.
- Leaves the prompts of chosen chats to you, picked from the menu bar.
- Keeps the Mac from idle sleep while on; logs screen lock and unlock.
- Template menu bar icon; app icon in the macOS glass style.
- Swift package with a tested core, build and install scripts, CI and tagged releases.
