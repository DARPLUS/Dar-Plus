/* Firebase Cloud Messaging service worker for Flutter Web. */
importScripts(
  'https://www.gstatic.com/firebasejs/12.19.0/firebase-app-compat.js',
);
importScripts(
  'https://www.gstatic.com/firebasejs/12.19.0/firebase-messaging-compat.js',
);

firebase.initializeApp({
  apiKey: 'AIzaSyBBr6ZEHLCYb30Qh07TzlWntn6WCr6NEH0',
  appId: '1:295698733625:web:2bd009897270b1d636cbe8',
  authDomain: 'darplus-edfbe.firebaseapp.com',
  projectId: 'darplus-edfbe',
  storageBucket: 'darplus-edfbe.firebasestorage.app',
  messagingSenderId: '295698733625',
});

firebase.messaging();
