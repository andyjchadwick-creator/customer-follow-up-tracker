# Customer Follow-Up Tracker

A beginner-friendly web app for tracking customer follow-ups.

## What this app does

This app helps an outside sales rep keep track of follow-up tasks in one place. You can:

- Add a follow-up with:
  - Customer name
  - Contact name
  - Opportunity/Product
  - Follow-up date
  - Notes
- View all follow-ups as clean cards
- Mark a follow-up complete or incomplete
- Delete a follow-up
- Sync data across devices with Firebase + Google sign-in
- Fallback to browser-only local storage if cloud config is missing

## Tech used

- HTML
- CSS
- JavaScript (vanilla + ES modules)
- Firebase Authentication (Google sign-in)
- Firebase Firestore
- Browser `localStorage` fallback mode

## How to run

1. Download or clone this repository.
2. Open the project folder.
3. Open `index.html` in your browser.

## Enable cross-device sync (Firebase)

1. Create a Firebase project at https://console.firebase.google.com.
2. Enable **Authentication > Sign-in method > Google**.
3. Enable **Firestore Database** in production or test mode.
4. Create a Web App in Firebase Project Settings.
5. Copy the config values into `script.js` in `firebaseConfig`.
6. Reload the app and click **Sign in with Google**.

After sign-in, follow-ups are saved under your user account and will appear on any device where you sign into the same Google account.

## Notes

- If `firebaseConfig` is blank, the app automatically runs in local-only mode.
- Local-only mode keeps data specific to that browser/device.
