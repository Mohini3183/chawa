importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyCEwUJ2jHphq1j-c9D1uIfR3bJHUBfUbmg",
  appId: "1:15967563010:web:302b5d7f8d662002b8e61b",
  messagingSenderId: "15967563010",
  projectId: "chawa-1",
  authDomain: "chawa-1.firebaseapp.com",
  storageBucket: "chawa-1.firebasestorage.app"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  const notificationTitle = payload.notification ? payload.notification.title : 'Chawa Notification';
  const notificationOptions = {
    body: payload.notification ? payload.notification.body : '',
    icon: '/icons/Icon-192.png'
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
