/**
 * Static legal text served as structured sections so the client can render
 * with its own typography. Bump `version` and `lastUpdatedAt` when the text
 * changes — the client can use that to prompt re-acceptance later.
 */

const UPDATED = '2026-12-16';
const VERSION = '3.6.0';

const PRIVACY_POLICY = {
  title: 'Privacy Policy',
  version: VERSION,
  lastUpdatedAt: UPDATED,
  intro:
    'KharchaSplit ("the app", "we") helps you split and track expenses with friends and groups, '
    + 'and keep your own expenses in Personal mode. This policy explains what we collect, why, '
    + 'who we share it with, and how you stay in control.',
  sections: [
    {
      heading: 'What we collect',
      paragraphs: [
        'Account: your phone number, name and password (stored only as a secure hash), and if you add them, your email address and profile photo.',
        'Location settings: your country, home currency and time zone, used to show amounts in your currency and to send reminders at a sensible time. We do not collect your GPS location.',
        'Payment details you choose to share: your UPI ID and a PayPal.me or Revolut.me link, so people who owe you can pay you.',
        'Groups and expenses: the groups you create or join, the expenses, splits, comments, receipts and payments you record, and recurring expenses you set up.',
        'Personal mode: the expenses, income, budgets, accounts and bills you add there.',
        'People you add: when you invite someone, their phone number and the name you give them, so the group can show them until they sign up and set their own name.',
        'Device and sign-in info: device name, operating system, app version and IP address of each signed-in session, so you can see and sign out sessions; and a push notification token for each device.',
        'Crash reports: technical details of app crashes (device model, OS version, error details), to fix bugs.',
      ],
    },
    {
      heading: 'Contacts, camera, microphone and SMS',
      paragraphs: [
        'Contacts: only if you allow it. The app reads your phone book on your device to let you pick friends, and sends their phone numbers to our server only to check who already uses KharchaSplit. These numbers are not stored and are not used for anything else. Names from your phone book stay on your device.',
        'Camera and photos: only when you add a receipt, a group photo or a profile photo. Receipt text is read on your phone; the photo is uploaded only if you save it with the expense.',
        'Microphone: only when you tap the mic to add an entry by voice. Your speech is turned into text by your phone\'s speech recognition service (Google on Android, Apple on iOS), which may process it on their servers. We receive only the resulting text if you save the entry.',
        'SMS: the app can fill in a one-time sign-in code from the SMS we send you. It cannot read your other messages.',
      ],
    },
    {
      heading: 'How we use it',
      paragraphs: [
        'To run the app: balances, splitting, syncing across your devices, converting currencies, reports, reminders and the notifications you turned on.',
        'To send emails you can control: payment receipts, reminders, and if turned on, the weekly summary and the monthly summary (which includes an Excel file of your month\'s expenses and payments). Security emails, such as a new sign-in, are always sent.',
        'To keep your account safe: verifying your phone and email, alerting you to new sign-ins, and letting you sign out other devices.',
        'To fix problems and improve the app, using crash reports and aggregated, non-identifying usage information.',
        'We do not sell your data, we do not show ads, and we do not use your data for advertising.',
      ],
    },
    {
      heading: 'Who can see what',
      paragraphs: [
        'Members of a group see the group\'s expenses, splits, comments, receipts, payments and balances, and the name and photo of each member.',
        'People who owe you in a group can see your UPI ID or payment link, if you added one, so they can pay you.',
        'Someone who has your phone number can see that you use KharchaSplit, with your name and photo, when they look for friends to invite.',
        'Personal mode is visible only to you.',
      ],
    },
    {
      heading: 'Services we use',
      paragraphs: [
        'We share data only with providers that help us run the app, and only what they need:',
        'Google Firebase: delivering push notifications (your device token and the notification text) and crash reports.',
        'Email delivery: sending verification codes, notifications and summaries to your email address.',
        'WhatsApp messaging (WATI): sending an invitation to a person you invite, with their phone number and your name.',
        'Exchange rate services (European Central Bank data via Frankfurter, and currency-api): we ask them for rates only; no personal data is sent.',
        'Hosting: our servers and database, where your data is stored.',
        'We may also disclose data if the law requires it.',
      ],
    },
    {
      heading: 'Your controls',
      paragraphs: [
        'Profile: change your name, email, photo, country and currency in Account.',
        'Notifications: turn push, email, each kind of notification, and the weekly and monthly summaries on or off in Account → Notifications.',
        'Permissions: allow or remove Contacts, Camera, Microphone and Notifications access anytime in your phone\'s settings.',
        'Sessions: see and sign out individual devices in Account → Security → Active sessions.',
        'Your data: download a copy in Account → Security → Download your data, or export your expenses as CSV.',
        'Delete account: Account → Security → Delete account (see below).',
      ],
    },
    {
      heading: 'How long we keep data',
      paragraphs: [
        'Your data is kept while you have an account.',
        'Signed-in sessions end after 365 days without use, or when you sign out or remove them.',
        'When you delete your account, it happens right away: your name, phone number, email, photo, password, UPI ID, payment link, devices, sessions, notification settings and all Personal mode data are removed. Expenses and payments in groups you shared stay, so the other members\' balances remain correct, but they show "Deleted user" instead of you. Your phone number can be used to sign up again.',
        'Backups are overwritten over time, after which deleted data is gone from them too.',
      ],
    },
    {
      heading: 'Security',
      paragraphs: [
        'Data travels over encrypted connections (HTTPS). Passwords are stored as a secure hash, and sign-in tokens are kept in your phone\'s secure storage. No system is perfectly secure, but we work to protect your data and will tell you about a breach that affects you as the law requires.',
      ],
    },
    {
      heading: 'Children',
      paragraphs: [
        'KharchaSplit is not meant for children. You should be 18 or older, or use the app with the consent of a parent or guardian.',
      ],
    },
    {
      heading: 'Changes to this policy',
      paragraphs: [
        'We will update this page when the app changes how it uses data, and change the "Last updated" date. For important changes we will tell you in the app or by email.',
      ],
    },
    {
      heading: 'Contact',
      paragraphs: [
        'Questions, requests to correct or delete your data, or complaints: email privacy@kharchasplit.com. We reply within 30 days.',
      ],
    },
  ],
};

const TERMS = {
  title: 'Terms of Service',
  version: VERSION,
  lastUpdatedAt: UPDATED,
  intro:
    'By creating an account or using KharchaSplit, you agree to these terms. They are written in plain language. '
    + 'Please also read our Privacy Policy.',
  sections: [
    {
      heading: 'Your account',
      paragraphs: [
        'You need a phone number you own to sign up. Keep your password private; you are responsible for what happens on your account.',
        'You should be 18 or older, or use the app with the consent of a parent or guardian.',
        'Give accurate details, and only add people to groups who have agreed to share expenses with you.',
      ],
    },
    {
      heading: 'What KharchaSplit does, and doesn\'t do',
      paragraphs: [
        'KharchaSplit is a record-keeping tool. It keeps track of shared expenses and who owes whom.',
        'The app does not hold, send or receive money. "Settle up" only records a payment you made outside the app. "Pay with UPI" and payment links open your own UPI or payment app; that payment is between you, the other person and that provider.',
        'Balances, splits, reports and summaries are only as accurate as the entries people make. Check them before you pay or rely on them.',
        'Currency conversion uses published exchange rates that may differ from the rate your bank or card uses. Converted amounts are estimates.',
        'Nothing in the app is financial, tax or legal advice.',
      ],
    },
    {
      heading: 'Acceptable use',
      paragraphs: [
        'Use the app for personal expense sharing and tracking, not for running a business, lending, or anything illegal.',
        'Don\'t add content that is offensive, harassing, or violates someone else\'s rights or privacy, and don\'t send invitations or reminders to people who don\'t want them.',
        'Don\'t try to break, overload, reverse-engineer or get unauthorised access to the app or other people\'s accounts.',
      ],
    },
    {
      heading: 'Your content',
      paragraphs: [
        'You own the expenses, notes, comments and photos you add. You allow us to store, process and show them to the people you share them with, only to provide the app.',
        'What you add to a group can be seen and edited by its members. Group members can also see changes in the group\'s activity and history.',
      ],
    },
    {
      heading: 'The service',
      paragraphs: [
        'We work to keep KharchaSplit available and your data safe, but we can\'t promise it will always be available or error-free. Some features may need a newer version of the app.',
        'We may add, change or remove features. We will tell you about important changes in the app.',
        'The app is provided "as is". To the extent the law allows, we are not responsible for losses caused by wrong entries, unpaid debts, payments made outside the app, or the service being unavailable.',
      ],
    },
    {
      heading: 'Ending your account',
      paragraphs: [
        'You can delete your account anytime in Account → Security. What is removed and what stays in shared groups is explained in the Privacy Policy.',
        'We may suspend or close an account that breaks these terms or the law.',
      ],
    },
    {
      heading: 'Changes and law',
      paragraphs: [
        'We may update these terms and will change the "Last updated" date. If you keep using the app after a change, you accept the new terms.',
        'These terms are governed by the laws of India.',
      ],
    },
    {
      heading: 'Contact',
      paragraphs: [
        'Questions about these terms? Email support@kharchasplit.com.',
      ],
    },
  ],
};

const getPrivacy = (_req, res) => {
  res.json({ success: true, data: PRIVACY_POLICY });
};

const getTerms = (_req, res) => {
  res.json({ success: true, data: TERMS });
};

export default { getPrivacy, getTerms };
