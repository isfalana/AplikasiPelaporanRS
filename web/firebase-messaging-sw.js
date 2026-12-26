// [MODIFIKASI] Firebase Cloud Messaging Service Worker untuk Web background notifications
importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.22.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyC4_3N66Iknj-RjUA_F9XXb9HBd1R__XGU',
  appId: '1:116105678437:web:2016b82bbeebe76a24c08c',
  messagingSenderId: '116105678437',
  projectId: 'mypermata-helpdesk',
  authDomain: 'mypermata-helpdesk.firebaseapp.com',
  storageBucket: 'mypermata-helpdesk.firebasestorage.app',
  measurementId: 'G-QP6X643PKK'
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  const notificationTitle = (payload.notification && payload.notification.title)
    ? payload.notification.title
    : 'MyPermata Helpdesk';
  const notificationOptions = {
    body: (payload.notification && payload.notification.body) ? payload.notification.body : '',
    icon: '/favicon.png',
    data: payload.data
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});

self.addEventListener('install', function(event) {
  self.skipWaiting();
});

self.addEventListener('activate', function(event) {
  event.waitUntil(self.clients.claim());
});

self.addEventListener('notificationclick', function(event) {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function(clientList) {
      for (var i = 0; i < clientList.length; i++) {
        var client = clientList[i];
        if ('focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow('/');
      }
    })
  );
});
