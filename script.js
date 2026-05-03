// A key to store data in localStorage.
const STORAGE_KEY = "customerFollowUps";

const form = document.getElementById("followUpForm");
const followUpList = document.getElementById("followUpList");
const emptyMessage = document.getElementById("emptyMessage");

// We'll keep all follow-ups in this array.
let followUps = loadFollowUps();

// First render when the page loads.
renderFollowUps();

// Handle form submission and add a follow-up.
form.addEventListener("submit", (event) => {
  event.preventDefault();

  const newFollowUp = {
    id: Date.now(),
    customerName: document.getElementById("customerName").value.trim(),
    contactName: document.getElementById("contactName").value.trim(),
    opportunity: document.getElementById("opportunity").value.trim(),
    followUpDate: document.getElementById("followUpDate").value,
    notes: document.getElementById("notes").value.trim(),
    completed: false,
  };

  followUps.unshift(newFollowUp);
  saveFollowUps();
  renderFollowUps();
  form.reset();
});

// Read follow-ups from localStorage.
function loadFollowUps() {
  const raw = localStorage.getItem(STORAGE_KEY);
  return raw ? JSON.parse(raw) : [];
}

// Save follow-ups into localStorage.
function saveFollowUps() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(followUps));
}

// Mark an item complete / incomplete.
function toggleComplete(id) {
  followUps = followUps.map((item) =>
    item.id === id ? { ...item, completed: !item.completed } : item
  );
  saveFollowUps();
  renderFollowUps();
}

// Delete an item.
function deleteFollowUp(id) {
  followUps = followUps.filter((item) => item.id !== id);
  saveFollowUps();
  renderFollowUps();
}

// Display follow-ups on the page.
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

// Use one click listener for all action buttons inside the card list.
followUpList.addEventListener("click", (event) => {
  const button = event.target.closest("button");
  if (!button) return;

  const id = Number(button.dataset.id);
  const action = button.dataset.action;

  if (action === "toggle") {
    toggleComplete(id);
  }

  if (action === "delete") {
    deleteFollowUp(id);
  }
});

// Convert YYYY-MM-DD into a friendly date for display.
function formatDate(dateString) {
  const date = new Date(dateString + "T00:00:00");
  return date.toLocaleDateString();
}

// Basic escaping to safely display user-entered text.
function escapeHtml(value) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
