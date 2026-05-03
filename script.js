import { initializeApp } from "https://www.gstatic.com/firebasejs/10.12.5/firebase-app.js";
import {
  getAuth,
  GoogleAuthProvider,
  signInWithPopup,
  signOut,
  onAuthStateChanged,
} from "https://www.gstatic.com/firebasejs/10.12.5/firebase-auth.js";
import {
  getFirestore,
  collection,
  addDoc,
  deleteDoc,
  doc,
  onSnapshot,
  orderBy,
  query,
  updateDoc,
} from "https://www.gstatic.com/firebasejs/10.12.5/firebase-firestore.js";

const STORAGE_KEY = "customerFollowUps";

// Replace these with your Firebase web app config values from Firebase Console.
const firebaseConfig = {
  apiKey: "",
  authDomain: "",
  projectId: "",
  storageBucket: "",
  messagingSenderId: "",
  appId: "",
};

const form = document.getElementById("followUpForm");
const followUpList = document.getElementById("followUpList");
const emptyMessage = document.getElementById("emptyMessage");
const syncStatus = document.getElementById("syncStatus");
const signInBtn = document.getElementById("signInBtn");
const signOutBtn = document.getElementById("signOutBtn");

let followUps = [];
let currentUser = null;
let unsubscribeCloud = null;

const cloudEnabled = Boolean(firebaseConfig.apiKey && firebaseConfig.projectId && firebaseConfig.appId);

if (!cloudEnabled) {
  syncStatus.textContent = "Cloud sync is OFF (Firebase config missing). Using this device only.";
  followUps = loadLocalFollowUps();
  renderFollowUps();
} else {
  const app = initializeApp(firebaseConfig);
  const auth = getAuth(app);
  const db = getFirestore(app);
  const provider = new GoogleAuthProvider();

  signInBtn.addEventListener("click", async () => {
    await signInWithPopup(auth, provider);
  });

  signOutBtn.addEventListener("click", async () => {
    await signOut(auth);
  });

  onAuthStateChanged(auth, (user) => {
    currentUser = user;
    if (!user) {
      syncStatus.textContent = "Cloud sync ready. Sign in to access your follow-ups on any device.";
      signInBtn.hidden = false;
      signOutBtn.hidden = true;
      followUps = [];
      renderFollowUps();
      if (unsubscribeCloud) unsubscribeCloud();
      return;
    }

    syncStatus.textContent = `Signed in as ${user.email || "Google user"}. Sync is ON.`;
    signInBtn.hidden = true;
    signOutBtn.hidden = false;

    const q = query(collection(db, "users", user.uid, "followUps"), orderBy("createdAt", "desc"));
    if (unsubscribeCloud) unsubscribeCloud();
    unsubscribeCloud = onSnapshot(q, (snapshot) => {
      followUps = snapshot.docs.map((d) => ({ id: d.id, ...d.data() }));
      renderFollowUps();
    });
  });

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    if (!currentUser) {
      alert("Please sign in first so your follow-ups sync across devices.");
      return;
    }

    const newFollowUp = {
      customerName: document.getElementById("customerName").value.trim(),
      contactName: document.getElementById("contactName").value.trim(),
      opportunity: document.getElementById("opportunity").value.trim(),
      followUpDate: document.getElementById("followUpDate").value,
      notes: document.getElementById("notes").value.trim(),
      completed: false,
      createdAt: Date.now(),
    };

    await addDoc(collection(db, "users", currentUser.uid, "followUps"), newFollowUp);
    form.reset();
  });

  followUpList.addEventListener("click", async (event) => {
    const button = event.target.closest("button");
    if (!button || !currentUser) return;

    const id = button.dataset.id;
    const action = button.dataset.action;
    const ref = doc(db, "users", currentUser.uid, "followUps", id);

    if (action === "toggle") {
      const item = followUps.find((entry) => entry.id === id);
      if (item) {
        await updateDoc(ref, { completed: !item.completed });
      }
    }

    if (action === "delete") {
      await deleteDoc(ref);
    }
  });
}

if (!cloudEnabled) {
  form.addEventListener("submit", (event) => {
    event.preventDefault();

    const newFollowUp = {
      id: String(Date.now()),
      customerName: document.getElementById("customerName").value.trim(),
      contactName: document.getElementById("contactName").value.trim(),
      opportunity: document.getElementById("opportunity").value.trim(),
      followUpDate: document.getElementById("followUpDate").value,
      notes: document.getElementById("notes").value.trim(),
      completed: false,
      createdAt: Date.now(),
    };

    followUps.unshift(newFollowUp);
    saveLocalFollowUps();
    renderFollowUps();
    form.reset();
  });

  followUpList.addEventListener("click", (event) => {
    const button = event.target.closest("button");
    if (!button) return;

    const id = button.dataset.id;
    const action = button.dataset.action;

    if (action === "toggle") {
      followUps = followUps.map((item) =>
        item.id === id ? { ...item, completed: !item.completed } : item
      );
      saveLocalFollowUps();
      renderFollowUps();
    }

    if (action === "delete") {
      followUps = followUps.filter((item) => item.id !== id);
      saveLocalFollowUps();
      renderFollowUps();
    }
  });
}

function loadLocalFollowUps() {
  const raw = localStorage.getItem(STORAGE_KEY);
  return raw ? JSON.parse(raw) : [];
}

function saveLocalFollowUps() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(followUps));
}

function renderFollowUps() {
  followUpList.innerHTML = "";
  emptyMessage.style.display = followUps.length === 0 ? "block" : "none";

  followUps.forEach((item) => {
    const card = document.createElement("article");
    card.className = `card ${item.completed ? "completed" : ""}`;

    card.innerHTML = `
      <div class="card-top">
        <div>
          <h3>${escapeHtml(item.customerName)}</h3>
          <p class="meta"><strong>Contact:</strong> ${escapeHtml(item.contactName)}</p>
          <p class="meta"><strong>Opportunity:</strong> ${escapeHtml(item.opportunity)}</p>
          <p class="meta"><strong>Date:</strong> ${formatDate(item.followUpDate)}</p>
        </div>
      </div>
      <p class="notes">${escapeHtml(item.notes)}</p>
      <div class="actions">
        <button class="action-btn complete-btn" data-action="toggle" data-id="${item.id}">
          ${item.completed ? "Mark Incomplete" : "Mark Complete"}
        </button>
        <button class="action-btn delete-btn" data-action="delete" data-id="${item.id}">
          Delete
        </button>
      </div>
    `;

    followUpList.appendChild(card);
  });
}

function formatDate(dateString) {
  if (!dateString) return "";
  const date = new Date(dateString + "T00:00:00");
  return date.toLocaleDateString();
}

function escapeHtml(value) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
