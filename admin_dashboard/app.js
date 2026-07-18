const state = { users: [], activities: [], apiUrl: localStorage.getItem('maremApiUrl') || 'http://127.0.0.1:5001' };
const $ = (selector) => document.querySelector(selector);
const apiInput = $('#api-url');
apiInput.value = state.apiUrl;

function api(path, options = {}) {
  const base = state.apiUrl.replace(/\/$/, '');
  const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
  return fetch(`${base}${path}`, { ...options, headers })
    .then(async (response) => { const body = await response.json().catch(() => ({})); if (!response.ok) throw new Error(body.error || 'Une erreur est survenue.'); return body; });
}
function escapeHtml(value = '') { return String(value).replace(/[&<>'"]/g, (char) => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', "'":'&#39;', '"':'&quot;' })[char]); }
function formatDate(value) { return value ? new Intl.DateTimeFormat('fr-FR', { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(value)) : 'Date non disponible'; }
function toast(message, error = false) { const node = $('#toast'); node.textContent = message; node.className = `toast show${error ? ' error' : ''}`; clearTimeout(toast.timer); toast.timer = setTimeout(() => { node.className = 'toast'; }, 3600); }

async function getActivityForUser(user) {
  const endpoint = user.role === 'tailleur' ? `/measurements/tailor/${user.id}` : `/measurements/client/${user.id}`;
  try {
    const data = await api(endpoint);
    return { user, measurements: data.measurements || [] };
  } catch (_) {
    // Une activité indisponible ne doit pas bloquer la gestion des comptes.
    return { user, measurements: [] };
  }
}
function setRefreshing(isRefreshing) {
  for (const button of [$('#refresh-button'), $('#quick-refresh')]) {
    if (!button) continue;
    button.disabled = isRefreshing;
    if (button.id === 'refresh-button') button.textContent = isRefreshing ? 'Chargement…' : '↻ Actualiser';
  }
}
async function loadDashboard() {
  state.apiUrl = apiInput.value.trim().replace(/\/$/, '') || 'http://127.0.0.1:5001';
  localStorage.setItem('maremApiUrl', state.apiUrl);
  $('#api-status').textContent = 'Chargement…';
  document.querySelector('.status-dot').classList.remove('online');
  setRefreshing(true);
  try {
    await api('/health');
    const data = await api('/admin/users');
    state.users = data.users || [];
    state.activities = await Promise.all(state.users.map(getActivityForUser));
    $('#api-status').textContent = 'Connectée';
    document.querySelector('.status-dot').classList.add('online');
    render();
  } catch (error) {
    $('#api-status').textContent = 'API indisponible';
    render();
    toast(`Impossible de joindre l'API : ${error.message}`, true);
  } finally {
    setRefreshing(false);
  }
}
function render() { renderMetrics(); renderUsers(); renderActivities(); }
function renderMetrics() {
  const clients = state.users.filter((user) => user.role === 'client');
  const tailors = state.users.filter((user) => user.role === 'tailleur');
  const totalMeasurements = state.activities.filter((item) => item.user.role === 'client').reduce((sum, item) => sum + item.measurements.length, 0);
  $('#users-count').textContent = state.users.length;
  $('#clients-count').textContent = clients.length;
  $('#tailors-count').textContent = tailors.length;
  $('#measurements-count').textContent = totalMeasurements;
}
function renderUsers() {
  const query = $('#user-search').value.trim().toLowerCase();
  const role = $('#role-filter').value;
  const filtered = state.users.filter((user) => (role === 'all' || user.role === role) && `${user.firstName} ${user.lastName} ${user.phone}`.toLowerCase().includes(query));
  $('#users-table').innerHTML = filtered.length ? filtered.map((user) => {
    const activity = state.activities.find((item) => item.user.id === user.id)?.measurements.length || 0;
    const activityLabel = user.role === 'tailleur' ? `${activity} reçue${activity > 1 ? 's' : ''}` : `${activity} créée${activity > 1 ? 's' : ''}`;
    return `<tr><td><span class="user-name">${escapeHtml(user.firstName)} ${escapeHtml(user.lastName)}</span><span class="user-id">ID ${escapeHtml(user.id)}</span></td><td><span class="role role-${escapeHtml(user.role)}">${user.role === 'tailleur' ? 'Tailleur' : 'Client'}</span></td><td>${escapeHtml(user.phone)}</td><td><button class="activity-button" data-details="${escapeHtml(user.id)}">${activityLabel} ›</button></td><td><button class="delete-button" data-delete="${escapeHtml(user.id)}" title="Supprimer ce compte">Supprimer</button></td></tr>`;
  }).join('') : '<tr><td colspan="5" class="empty">Aucun utilisateur trouvé.</td></tr>';
}
function renderActivities() {
  const entries = state.activities.flatMap(({ user, measurements }) => measurements.map((measurement) => ({ user, measurement }))).sort((a, b) => new Date(b.measurement.createdAt) - new Date(a.measurement.createdAt));
  $('#activity-count').textContent = `${entries.length} événement${entries.length > 1 ? 's' : ''}`;
  $('#activity-list').innerHTML = entries.length ? entries.slice(0, 10).map(({ user, measurement }) => {
    const text = user.role === 'tailleur' ? `${measurement.clientName || 'Un client'} a partagé une mesure avec ${user.firstName} ${user.lastName}` : `${user.firstName} ${user.lastName} a créé une mesure de ${measurement.heightCm} cm`;
    return `<article class="activity-item"><span class="activity-symbol">${user.role === 'tailleur' ? '✂' : '⌁'}</span><div><strong>${escapeHtml(text)}</strong><small>${formatDate(measurement.createdAt)}</small></div></article>`;
  }).join('') : '<p class="empty">Aucune mesure enregistrée pour le moment.</p>';
}
function showDetails(id) {
  const item = state.activities.find((entry) => String(entry.user.id) === String(id)); if (!item) return;
  const { user, measurements } = item;
  $('#details-title').textContent = `${user.firstName} ${user.lastName}`;
  const label = user.role === 'tailleur' ? 'Mesures reçues' : 'Mesures créées';
  $('#details-content').innerHTML = `<p class="subtitle">${label} : ${measurements.length}</p>${measurements.length ? `<div class="measurement-list">${measurements.map((m) => `<article class="measurement"><strong>${user.role === 'tailleur' ? escapeHtml(m.clientName || 'Client') : `Mesure de ${escapeHtml(m.heightCm)} cm`}</strong><span>${formatDate(m.createdAt)} · ${Object.keys(m.values || {}).length} valeurs calculées</span></article>`).join('')}</div>` : '<p class="empty">Aucune mesure disponible.</p>'}`;
  $('#details-dialog').showModal();
}
async function deleteUser(id) {
  const user = state.users.find((item) => String(item.id) === String(id));
  if (!user || !confirm(`Supprimer le compte de ${user.firstName} ${user.lastName} ? Cette action supprimera aussi ses mesures.`)) return;
  const button = document.querySelector(`[data-delete="${id}"]`);
  if (button) { button.disabled = true; button.textContent = 'Suppression…'; }
  try { await api(`/admin/users/${id}`, { method: 'DELETE' }); toast('Compte supprimé.'); await loadDashboard(); }
  catch (error) { toast(error.message, true); if (button) { button.disabled = false; button.textContent = 'Supprimer'; } }
}
function openUserDialog() { $('#form-error').textContent = ''; $('#user-form').reset(); $('#user-dialog').showModal(); }
async function createUser(event) {
  event.preventDefault();
  const submitButton = event.currentTarget.querySelector('[type="submit"]');
  const form = new FormData(event.currentTarget); const body = Object.fromEntries(form.entries());
  submitButton.disabled = true; submitButton.textContent = 'Création…'; $('#form-error').textContent = '';
  try { await api('/auth/register', { method: 'POST', body: JSON.stringify(body) }); $('#user-dialog').close(); toast('Compte créé avec succès.'); await loadDashboard(); }
  catch (error) { $('#form-error').textContent = error.message; }
  finally { submitButton.disabled = false; submitButton.textContent = 'Créer le compte'; }
}

$('#refresh-button').addEventListener('click', loadDashboard); $('#quick-refresh').addEventListener('click', loadDashboard); $('#open-add-user').addEventListener('click', openUserDialog); $('#quick-add-user').addEventListener('click', openUserDialog); $('#user-form').addEventListener('submit', createUser); $('#user-search').addEventListener('input', renderUsers); $('#role-filter').addEventListener('change', renderUsers);
document.addEventListener('click', (event) => {
  if (!(event.target instanceof Element)) return;
  const close = event.target.closest('[data-close-dialog]'); if (close) close.closest('dialog').close();
  const detail = event.target.closest('[data-details]'); if (detail) showDetails(detail.dataset.details);
  const remove = event.target.closest('[data-delete]'); if (remove) deleteUser(remove.dataset.delete);
});
document.querySelectorAll('.nav-link').forEach((link) => link.addEventListener('click', () => {
  document.querySelectorAll('.nav-link').forEach((item) => item.classList.remove('active'));
  link.classList.add('active');
}));
loadDashboard();
