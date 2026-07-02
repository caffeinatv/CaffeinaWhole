// ========== Configuration ==========
const CONFIG = {
  supabase: {
    url: 'https://etzaijkcgdnavgfvgxkg.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImV0emFpamtjZ2RuYXZnZnZneGtnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIwMjU3MDMsImV4cCI6MjA4NzYwMTcwM30.CXRsBvWrRDpYUU-fyR4hpuxHSveQgPaFYrplN0GPtj0',
  },
  bunny: {
    apiKey: 'b87fb037-7105-4086-a2b94b1f0cee-9a31-44d2',
    libraryId: 606865,
    cdnHostname: 'vz-bf01ee84-2b6.b-cdn.net',
  },
};

// ========== Supabase Client ==========
const supabase = {
  headers() {
    return {
      'apikey': CONFIG.supabase.anonKey,
      'Authorization': `Bearer ${CONFIG.supabase.anonKey}`,
      'Content-Type': 'application/json',
      'Prefer': 'return=representation',
    };
  },
  async select(table, query = '') {
    const res = await fetch(`${CONFIG.supabase.url}/rest/v1/${table}?${query}`, { headers: this.headers() });
    if (!res.ok) throw new Error(`SELECT ${table} failed: ${res.status}`);
    return res.json();
  },
  async insert(table, data) {
    const res = await fetch(`${CONFIG.supabase.url}/rest/v1/${table}`, {
      method: 'POST', headers: this.headers(), body: JSON.stringify(data),
    });
    if (!res.ok) throw new Error(`INSERT ${table} failed: ${res.status}`);
    return res.json();
  },
  async update(table, data, column, value) {
    const res = await fetch(`${CONFIG.supabase.url}/rest/v1/${table}?${column}=eq.${value}`, {
      method: 'PATCH', headers: this.headers(), body: JSON.stringify(data),
    });
    if (!res.ok) throw new Error(`UPDATE ${table} failed: ${res.status}`);
    return res.json();
  },
  async remove(table, column, value) {
    const res = await fetch(`${CONFIG.supabase.url}/rest/v1/${table}?${column}=eq.${value}`, {
      method: 'DELETE', headers: this.headers(),
    });
    if (!res.ok) throw new Error(`DELETE ${table} failed: ${res.status}`);
  },
};

// ========== Bunny Stream API ==========
const bunny = {
  headers() { return { 'AccessKey': CONFIG.bunny.apiKey }; },

  async createVideo(title) {
    const res = await fetch(`https://video.bunnycdn.com/library/${CONFIG.bunny.libraryId}/videos`, {
      method: 'POST', headers: { ...this.headers(), 'Content-Type': 'application/json' },
      body: JSON.stringify({ title }),
    });
    if (!res.ok) throw new Error(`Bunny create failed: ${res.status}`);
    return res.json();
  },

  async uploadVideo(videoId, file, onProgress) {
    return new Promise((resolve, reject) => {
      const xhr = new XMLHttpRequest();
      xhr.open('PUT', `https://video.bunnycdn.com/library/${CONFIG.bunny.libraryId}/videos/${videoId}`);
      xhr.setRequestHeader('AccessKey', CONFIG.bunny.apiKey);
      xhr.upload.onprogress = (e) => {
        if (e.lengthComputable && onProgress) onProgress(Math.round((e.loaded / e.total) * 100));
      };
      xhr.onload = () => xhr.status >= 200 && xhr.status < 300 ? resolve() : reject(new Error(`Upload failed: ${xhr.status}`));
      xhr.onerror = () => reject(new Error('Upload network error'));
      xhr.send(file);
    });
  },

  async deleteVideo(videoId) {
    const res = await fetch(`https://video.bunnycdn.com/library/${CONFIG.bunny.libraryId}/videos/${videoId}`, {
      method: 'DELETE', headers: this.headers(),
    });
    if (!res.ok) throw new Error(`Bunny delete failed: ${res.status}`);
  },

  getPlaybackUrl(id) { return `https://${CONFIG.bunny.cdnHostname}/${id}/playlist.m3u8`; },
  getThumbnailUrl(id) { return `https://${CONFIG.bunny.cdnHostname}/${id}/thumbnail.jpg`; },
};

// ========== State ==========
let allTags = [];
let selectedTags = new Set();
let allVideos = [];
let confirmCallback = null;
let editVideoId = null;
let editSelectedTags = new Set();

// Bulk upload queue
let uploadQueue = []; // { id, file, caption, bunnyVideoId, status: 'waiting'|'uploading'|'done'|'error', progress: 0 }
let nextQueueId = 0;

// ========== Init ==========
document.addEventListener('DOMContentLoaded', () => {
  initNavigation();
  initDropZone();
  initPublishButton();
  initTagPage();
  loadTags();
  loadOverview();
});

// ========== Navigation ==========
function initNavigation() {
  document.querySelectorAll('.nav-item').forEach(item => {
    item.addEventListener('click', (e) => {
      e.preventDefault();
      switchToPage(item.dataset.page);
    });
  });
}

function switchToPage(page) {
  document.querySelectorAll('.nav-item').forEach(i => i.classList.remove('active'));
  document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
  document.querySelector(`.nav-item[data-page="${page}"]`)?.classList.add('active');
  document.getElementById(`page-${page}`)?.classList.add('active');

  if (page === 'overview') loadOverview();
  if (page === 'library') loadVideos();
  if (page === 'tags') loadTagList();
  if (page === 'algorithm') loadAlgorithmConfig();
}

// ========== Overview ==========
async function loadOverview() {
  try {
    const videos = await supabase.select('videos', 'select=id,caption,thumbnail_url,view_count,like_count,comment_count,is_published,published_at,bunny_video_id&order=published_at.desc');

    const totalVideos = videos.length;
    const totalViews = videos.reduce((s, v) => s + (v.view_count || 0), 0);
    const totalLikes = videos.reduce((s, v) => s + (v.like_count || 0), 0);
    const totalComments = videos.reduce((s, v) => s + (v.comment_count || 0), 0);

    animateCounter('statTotalVideos', totalVideos);
    animateCounter('statTotalViews', totalViews);
    animateCounter('statTotalLikes', totalLikes);
    animateCounter('statTotalComments', totalComments);

    // Render recent videos table
    const recent = videos.slice(0, 5);
    const tableEl = document.getElementById('recentVideosTable');

    if (!recent.length) {
      tableEl.innerHTML = '<div class="empty-state"><div class="empty-icon">📹</div><p>No videos yet. Upload your first video!</p></div>';
      return;
    }

    tableEl.innerHTML = `
      <table class="data-table">
        <thead><tr>
          <th class="thumb-cell"></th>
          <th>Caption</th>
          <th>Views</th>
          <th>Likes</th>
          <th>Comments</th>
          <th>Status</th>
          <th>Published</th>
        </tr></thead>
        <tbody>
          ${recent.map(v => `
            <tr>
              <td class="thumb-cell"><img src="${v.thumbnail_url}" onerror="this.src='data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 width=%2240%22 height=%2256%22><rect fill=%22%231a1a25%22 width=%2240%22 height=%2256%22/></svg>'"></td>
              <td class="caption-cell">${v.caption || 'Untitled'}</td>
              <td class="meta-cell">${formatCount(v.view_count || 0)}</td>
              <td class="meta-cell">${formatCount(v.like_count || 0)}</td>
              <td class="meta-cell">${formatCount(v.comment_count || 0)}</td>
              <td><span class="status-badge ${v.is_published ? 'published' : 'draft'}">${v.is_published ? 'Live' : 'Draft'}</span></td>
              <td class="meta-cell">${timeAgo(v.published_at)}</td>
            </tr>
          `).join('')}
        </tbody>
      </table>
    `;
  } catch (err) {
    console.error('Failed to load overview:', err);
  }
}

function animateCounter(id, target) {
  const el = document.getElementById(id);
  const duration = 600;
  const start = performance.now();
  const from = 0;
  function tick(now) {
    const t = Math.min((now - start) / duration, 1);
    const eased = 1 - Math.pow(1 - t, 3);
    el.textContent = formatCount(Math.round(from + (target - from) * eased));
    if (t < 1) requestAnimationFrame(tick);
  }
  requestAnimationFrame(tick);
}

// ========== Drop Zone (Bulk) ==========
function initDropZone() {
  const dropZone = document.getElementById('dropZone');
  const fileInput = document.getElementById('fileInput');
  dropZone.addEventListener('click', () => fileInput.click());
  dropZone.addEventListener('dragover', (e) => { e.preventDefault(); dropZone.classList.add('drag-over'); });
  dropZone.addEventListener('dragleave', () => dropZone.classList.remove('drag-over'));
  dropZone.addEventListener('drop', (e) => {
    e.preventDefault(); dropZone.classList.remove('drag-over');
    if (e.dataTransfer.files.length) handleFilesSelected(Array.from(e.dataTransfer.files));
  });
  fileInput.addEventListener('change', (e) => {
    if (e.target.files.length) handleFilesSelected(Array.from(e.target.files));
    e.target.value = ''; // allow re-selecting same files
  });
}

function handleFilesSelected(files) {
  const videoFiles = files.filter(f => f.type.startsWith('video/'));
  const oversized = videoFiles.filter(f => f.size > 500 * 1024 * 1024);

  if (!videoFiles.length) { showToast('Please select video files', 'error'); return; }
  if (oversized.length) { showToast(`${oversized.length} file(s) exceed 500MB limit and were skipped`, 'error'); }

  const validFiles = videoFiles.filter(f => f.size <= 500 * 1024 * 1024);

  // Add to queue
  validFiles.forEach(file => {
    const id = nextQueueId++;
    const nameWithoutExt = file.name.replace(/\.[^/.]+$/, '').replace(/[-_]/g, ' ');
    uploadQueue.push({
      id,
      file,
      caption: nameWithoutExt,
      bunnyVideoId: null,
      status: 'waiting',
      progress: 0,
      objectUrl: URL.createObjectURL(file),
    });
  });

  renderQueue();
  startUploads();
}

function renderQueue() {
  const container = document.getElementById('uploadQueue');

  if (!uploadQueue.length) {
    container.classList.add('hidden');
    updateBulkStatus();
    return;
  }

  container.classList.remove('hidden');
  container.innerHTML = uploadQueue.map(item => `
    <div class="queue-card" id="queue-${item.id}">
      <div class="queue-thumb-placeholder">🎥</div>
      <div class="queue-info">
        <div class="queue-name">${item.file.name}</div>
        <div class="queue-size">${formatFileSize(item.file.size)}</div>
        <input type="text" class="queue-caption-input" 
               value="${item.caption}" 
               placeholder="Caption for this video..."
               onchange="updateQueueCaption(${item.id}, this.value)"
               ${item.status === 'done' || item.status === 'uploading' ? '' : ''}>
        <div class="queue-progress">
          <div class="queue-progress-fill" id="qprog-${item.id}" style="width:${item.progress}%"></div>
        </div>
      </div>
      <div class="queue-right">
        <span class="queue-percent" id="qpct-${item.id}">${item.status === 'done' ? '✅' : item.status === 'error' ? '❌' : item.progress + '%'}</span>
        <span class="queue-status ${item.status}" id="qstat-${item.id}">${item.status}</span>
        ${item.status !== 'uploading' ? `<button class="queue-remove" onclick="removeFromQueue(${item.id})" title="Remove">×</button>` : ''}
      </div>
    </div>
  `).join('');

  updateBulkStatus();
}

function updateQueueCaption(id, value) {
  const item = uploadQueue.find(q => q.id === id);
  if (item) item.caption = value;
}

function removeFromQueue(id) {
  const item = uploadQueue.find(q => q.id === id);
  if (item && item.objectUrl) URL.revokeObjectURL(item.objectUrl);
  uploadQueue = uploadQueue.filter(q => q.id !== id);
  renderQueue();
}

function updateBulkStatus() {
  const statusEl = document.getElementById('bulkStatus');
  const publishBtn = document.getElementById('publishBtn');
  const total = uploadQueue.length;
  const done = uploadQueue.filter(q => q.status === 'done').length;
  const uploading = uploadQueue.filter(q => q.status === 'uploading').length;
  const errors = uploadQueue.filter(q => q.status === 'error').length;

  if (!total) {
    statusEl.classList.add('hidden');
    publishBtn.disabled = true;
    publishBtn.innerHTML = '<span class="btn-icon">🚀</span> Publish All Videos';
    return;
  }

  statusEl.classList.remove('hidden');

  if (done === total) {
    statusEl.className = 'bulk-status all-done';
    statusEl.textContent = `✅ All ${total} videos uploaded and ready to publish!`;
    publishBtn.disabled = false;
  } else if (uploading > 0) {
    statusEl.className = 'bulk-status';
    statusEl.textContent = `⏳ Uploading ${uploading} of ${total} videos... (${done} done${errors ? `, ${errors} failed` : ''})`;
    publishBtn.disabled = true;
  } else if (errors > 0 && done > 0) {
    statusEl.className = 'bulk-status all-done';
    statusEl.textContent = `${done} uploaded, ${errors} failed. You can publish the successful ones.`;
    publishBtn.disabled = false;
  } else {
    statusEl.className = 'bulk-status';
    statusEl.textContent = `${total} video(s) queued`;
    publishBtn.disabled = true;
  }

  publishBtn.innerHTML = `<span class="btn-icon">🚀</span> Publish ${done} Video${done !== 1 ? 's' : ''}`;
}

// ========== Parallel Upload Engine ==========
const MAX_CONCURRENT = 3;
let activeUploads = 0;

async function startUploads() {
  const waiting = uploadQueue.filter(q => q.status === 'waiting');

  while (activeUploads < MAX_CONCURRENT && waiting.length > 0) {
    const item = waiting.shift();
    activeUploads++;
    uploadSingleFile(item).finally(() => {
      activeUploads--;
      startUploads(); // try to start next
    });
  }
}

async function uploadSingleFile(item) {
  item.status = 'uploading';
  updateQueueCardStatus(item);
  updateBulkStatus();

  try {
    // Create video on Bunny
    const video = await bunny.createVideo(item.file.name);
    item.bunnyVideoId = video.guid;

    // Upload file
    await bunny.uploadVideo(video.guid, item.file, (pct) => {
      item.progress = pct;
      const progEl = document.getElementById(`qprog-${item.id}`);
      const pctEl = document.getElementById(`qpct-${item.id}`);
      if (progEl) progEl.style.width = `${pct}%`;
      if (pctEl) pctEl.textContent = `${pct}%`;
    });

    item.status = 'done';
    item.progress = 100;
  } catch (err) {
    item.status = 'error';
    console.error(`Upload failed for ${item.file.name}:`, err);
  }

  updateQueueCardStatus(item);
  updateBulkStatus();
}

function updateQueueCardStatus(item) {
  const statEl = document.getElementById(`qstat-${item.id}`);
  const pctEl = document.getElementById(`qpct-${item.id}`);
  const progEl = document.getElementById(`qprog-${item.id}`);

  if (statEl) { statEl.className = `queue-status ${item.status}`; statEl.textContent = item.status; }
  if (progEl) progEl.style.width = `${item.progress}%`;
  if (pctEl) pctEl.textContent = item.status === 'done' ? '✅' : item.status === 'error' ? '❌' : `${item.progress}%`;
}

// ========== Publish All ==========
function initPublishButton() {
  document.getElementById('publishBtn').addEventListener('click', publishAll);
}

async function publishAll() {
  const readyItems = uploadQueue.filter(q => q.status === 'done');
  if (!readyItems.length) return;

  const btn = document.getElementById('publishBtn');
  btn.disabled = true;
  btn.innerHTML = '<span class="btn-icon">⏳</span> Publishing...';

  const creatorName = document.getElementById('creatorName').value.trim() || 'CaffeinaTv';
  let published = 0;
  let failed = 0;

  for (const item of readyItems) {
    try {
      const [video] = await supabase.insert('videos', {
        bunny_video_id: item.bunnyVideoId,
        playback_url: bunny.getPlaybackUrl(item.bunnyVideoId),
        thumbnail_url: bunny.getThumbnailUrl(item.bunnyVideoId),
        caption: item.caption || null,
        creator_name: creatorName,
        is_published: true,
        published_at: new Date().toISOString(),
      });

      if (selectedTags.size > 0) {
        await supabase.insert('video_tags', Array.from(selectedTags).map(tagId => ({ video_id: video.id, tag_id: tagId })));
      }

      published++;
    } catch (err) {
      console.error(`Publish failed for ${item.file.name}:`, err);
      failed++;
    }
  }

  if (published > 0) {
    showToast(`🎉 ${published} video${published !== 1 ? 's' : ''} published!${failed ? ` (${failed} failed)` : ''}`, 'success');
    resetUploadForm();
  } else {
    showToast('Publishing failed. Please try again.', 'error');
    btn.disabled = false;
    btn.innerHTML = `<span class="btn-icon">🚀</span> Publish ${readyItems.length} Videos`;
  }
}

function resetUploadForm() {
  uploadQueue.forEach(q => { if (q.objectUrl) URL.revokeObjectURL(q.objectUrl); });
  uploadQueue = [];
  selectedTags.clear();
  document.getElementById('creatorName').value = 'CaffeinaTv';
  document.getElementById('publishBtn').disabled = true;
  document.getElementById('publishBtn').innerHTML = '<span class="btn-icon">🚀</span> Publish All Videos';
  document.getElementById('uploadQueue').classList.add('hidden');
  document.getElementById('uploadQueue').innerHTML = '';
  document.getElementById('bulkStatus').classList.add('hidden');
  renderTagSelector();
}

// ========== Tags ==========
async function loadTags() {
  try {
    allTags = await supabase.select('tags', 'order=name.asc');
    renderTagSelector();
  } catch (err) { console.error('Failed to load tags:', err); }
}

function renderTagSelector() {
  const container = document.getElementById('tagSelector');
  if (!container) return;
  container.innerHTML = allTags.map(tag => `
    <span class="tag-chip ${selectedTags.has(tag.id) ? 'selected' : ''}"
          data-id="${tag.id}" onclick="toggleTag(${tag.id})">
      #${tag.name}
    </span>
  `).join('');
}

function toggleTag(id) {
  if (selectedTags.has(id)) selectedTags.delete(id);
  else selectedTags.add(id);
  renderTagSelector();
}

// ========== Video Library ==========
async function loadVideos() {
  const grid = document.getElementById('videoGrid');
  grid.innerHTML = '<div class="loading-spinner"></div>';

  const sort = document.getElementById('sortSelect')?.value || 'published_at.desc';
  const [col, dir] = sort.split('.');

  try {
    const videos = await supabase.select('videos', `order=${col}.${dir}`);
    allVideos = videos;
    const videoTags = await supabase.select('video_tags', 'select=video_id,tag_id,tags(name)');
    const tagMap = {};
    videoTags.forEach(vt => {
      if (!tagMap[vt.video_id]) tagMap[vt.video_id] = [];
      if (vt.tags) tagMap[vt.video_id].push(vt.tags.name);
    });

    if (!videos.length) {
      grid.innerHTML = '<div class="empty-state"><div class="empty-icon">🎬</div><p>No videos uploaded yet</p></div>';
      return;
    }

    renderVideoGrid(videos, tagMap);
  } catch (err) {
    grid.innerHTML = `<div class="empty-state"><p>⚠️ Failed to load videos: ${err.message}</p></div>`;
  }
}

function renderVideoGrid(videos, tagMap = {}) {
  const grid = document.getElementById('videoGrid');
  grid.innerHTML = videos.map(v => {
    const safeCaption = (v.caption || 'Untitled').replace(/'/g, "\\'").replace(/"/g, '&quot;');
    return `
    <div class="video-card" id="video-${v.id}">
      <div class="thumb-wrap" onclick="openVideoModal('${v.bunny_video_id}', '${safeCaption}', ${v.view_count || 0}, ${v.like_count || 0}, ${v.comment_count || 0})">
        <img class="video-thumb" src="${v.thumbnail_url}" alt="${v.caption || 'Video'}"
             onerror="this.outerHTML='<div class=\\'video-thumb-placeholder\\'>🎥</div>'">
        <div class="video-play-overlay"><div class="play-icon">▶</div></div>
      </div>
      <div class="video-info">
        <div class="video-caption">${v.caption || 'Untitled'}</div>
        <div class="video-stats">
          <span>👁️ ${formatCount(v.view_count || 0)}</span>
          <span>❤️ ${formatCount(v.like_count || 0)}</span>
          <span>💬 ${formatCount(v.comment_count || 0)}</span>
        </div>
      </div>
      ${tagMap[v.id] ? `<div class="video-tags">${tagMap[v.id].map(t => `<span class="video-tag">#${t}</span>`).join('')}</div>` : ''}
      <div class="video-actions">
        <button class="btn-card" onclick="event.stopPropagation();openEditModal('${v.id}')">
          ✏️ Edit
        </button>
        <button class="btn-card" onclick="event.stopPropagation();togglePublish('${v.id}', ${!v.is_published})">
          ${v.is_published ? '🔴 Unpublish' : '🟢 Publish'}
        </button>
        <button class="btn-card danger" onclick="event.stopPropagation();confirmDeleteVideo('${v.id}', '${v.bunny_video_id}', '${(v.caption || 'Untitled').replace(/'/g, "\\'")}')">
          🗑️ Delete
        </button>
      </div>
    </div>
  `}).join('');
}

function filterVideos() {
  const q = document.getElementById('searchInput').value.toLowerCase();
  const filtered = allVideos.filter(v => (v.caption || '').toLowerCase().includes(q));
  renderVideoGrid(filtered);
}

async function togglePublish(videoId, publish) {
  try {
    await supabase.update('videos', { is_published: publish }, 'id', videoId);
    showToast(publish ? 'Video published!' : 'Video unpublished', 'success');
    loadVideos();
  } catch (err) { showToast(`Failed: ${err.message}`, 'error'); }
}

function confirmDeleteVideo(videoId, bunnyVideoId, caption) {
  showConfirm(
    'Delete Video',
    `Are you sure you want to delete "${caption}"? This will permanently remove it from both Bunny Stream and the app.`,
    () => deleteVideo(videoId, bunnyVideoId)
  );
}

async function deleteVideo(videoId, bunnyVideoId) {
  try {
    await supabase.remove('video_tags', 'video_id', videoId);
    await supabase.remove('videos', 'id', videoId);
    try { await bunny.deleteVideo(bunnyVideoId); } catch (e) { }
    showToast('Video deleted', 'success');
    document.getElementById(`video-${videoId}`)?.remove();
  } catch (err) { showToast(`Delete failed: ${err.message}`, 'error'); }
}

// ========== Tag Management ==========
function initTagPage() {
  document.getElementById('addTagBtn').addEventListener('click', addTag);
  document.getElementById('newTagInput').addEventListener('keypress', (e) => { if (e.key === 'Enter') addTag(); });
}

async function loadTagList() {
  const container = document.getElementById('tagList');
  try {
    const tags = await supabase.select('tags', 'order=name.asc');
    allTags = tags;
    // Get usage counts
    const vtags = await supabase.select('video_tags', 'select=tag_id');
    const counts = {};
    vtags.forEach(vt => { counts[vt.tag_id] = (counts[vt.tag_id] || 0) + 1; });

    container.innerHTML = tags.map(tag => `
      <div class="tag-badge">
        <span>#${tag.name}</span>
        <span class="tag-count">${counts[tag.id] || 0} videos</span>
        <button class="tag-delete" onclick="confirmDeleteTag(${tag.id}, '${tag.name}')" title="Delete">×</button>
      </div>
    `).join('');
  } catch (err) {
    container.innerHTML = `<p style="color:var(--text-muted)">Failed to load tags</p>`;
  }
}

async function addTag() {
  const input = document.getElementById('newTagInput');
  const name = input.value.trim();
  if (!name) return;
  try {
    await supabase.insert('tags', { name });
    input.value = '';
    showToast(`Tag "${name}" created!`, 'success');
    loadTagList(); loadTags();
  } catch (err) { showToast(`Failed: ${err.message}`, 'error'); }
}

function confirmDeleteTag(tagId, name) {
  showConfirm('Delete Tag', `Delete "#${name}"? It will be removed from all videos.`, () => deleteTag(tagId));
}

async function deleteTag(tagId) {
  try {
    await supabase.remove('video_tags', 'tag_id', tagId);
    await supabase.remove('tags', 'id', tagId);
    showToast('Tag deleted', 'success');
    loadTagList(); loadTags();
  } catch (err) { showToast(`Delete failed: ${err.message}`, 'error'); }
}

// ========== Confirm Modal ==========
function showConfirm(title, message, callback) {
  document.getElementById('confirmTitle').textContent = title;
  document.getElementById('confirmMessage').textContent = message;
  document.getElementById('confirmModal').classList.remove('hidden');
  const actionBtn = document.getElementById('confirmAction');
  actionBtn.onclick = () => { closeConfirm(); callback(); };
}

function closeConfirm() {
  document.getElementById('confirmModal').classList.add('hidden');
}

// ========== Toast ==========
function showToast(message, type = 'success') {
  const toast = document.getElementById('toast');
  toast.textContent = message;
  toast.className = `toast ${type}`;
  toast.classList.remove('hidden');
  setTimeout(() => toast.classList.add('hidden'), 4000);
}

// ========== Algorithm Control ==========
const WEIGHT_CONFIG = {
  weight_like: {
    label: 'Like Weight', hint: 'How much each like boosts a video\'s score', min: 0, max: 10, step: 0.5,
    info: 'Controls how strongly likes influence video ranking. A video with 10 likes at weight 2.0 gets a score of 20 from likes alone. Higher = likes matter more.',
    example: 'Default: 1.0 · Set to 0 to ignore likes entirely · Set to 5+ to heavily favor liked content'
  },
  weight_comment: {
    label: 'Comment Weight', hint: 'How much each comment boosts score', min: 0, max: 10, step: 0.5,
    info: 'Comments indicate deeper engagement than likes. This weight is typically set higher than Like Weight because commenting requires more effort.',
    example: 'Default: 1.5 · A video with 5 comments at weight 1.5 gets 7.5 score from comments'
  },
  weight_watch_completion: {
    label: 'Watch Completion Weight', hint: 'Bonus for videos users watch to the end', min: 0, max: 10, step: 0.5,
    info: 'Rewards videos that keep viewers watching until the end. This is the strongest engagement signal — if users finish your video, it\'s genuinely interesting. The completion rate (0-1) is multiplied by this weight.',
    example: 'Default: 2.0 · A video with 80% avg completion at weight 2.0 gets 1.6 bonus score'
  },
  weight_recency: {
    label: 'Recency Weight', hint: 'How much newer videos are prioritized', min: 0, max: 10, step: 0.5,
    info: 'Controls how much the algorithm favors fresh content. Higher values push newer videos to the top of the feed even if they have fewer likes/views. Uses an exponential decay formula based on video age.',
    example: 'Default: 1.0 · Set to 3+ to create a "what\'s new" style feed · Set to 0 for purely engagement-based ranking'
  },
  boost_multiplier: {
    label: 'Boost Multiplier', hint: 'Manual boost for promoted videos', min: 1, max: 20, step: 0.5,
    info: 'When a video is marked as "boosted" (promoted), its final score is multiplied by this value. Use this to guarantee certain videos appear prominently in the feed regardless of organic engagement.',
    example: 'Default: 3.0 · At 3x, a boosted video with score 10 becomes 30 · At 10x, it dominates the feed'
  },
};
const SETTINGS_CONFIG = {
  max_video_age_days: {
    label: 'Max Video Age (days)', hint: 'Videos older than this won\'t appear in feed', min: 1, max: 365,
    info: 'Sets the content freshness window. Videos published more than this many days ago are excluded from the For You feed entirely. Does NOT affect the Explore page, which shows all videos.',
    example: 'Default: 30 days · Set to 7 for a very fresh feed · Set to 365 to include a full year of content'
  },
  page_size: {
    label: 'Page Size', hint: 'Videos per feed load', min: 1, max: 50,
    info: 'How many videos are loaded each time the user scrolls to load more content. Smaller values = faster initial load but more frequent loading. Larger values = slower load but smoother scrolling experience.',
    example: 'Default: 10 · Set to 5 for slow connections · Set to 20 for power users'
  },
};
const DEFAULTS = {
  weight_like: 1.0, weight_comment: 1.5, weight_watch_completion: 2.0,
  weight_recency: 1.0, boost_multiplier: 3.0, max_video_age_days: 30, page_size: 10,
};
let algoConfig = {};

async function loadAlgorithmConfig() {
  try {
    const rows = await supabase.select('feed_algorithm_config', 'order=key.asc');
    algoConfig = {};
    rows.forEach(r => { algoConfig[r.key] = parseFloat(r.value); });
    renderWeightSliders();
    renderFeedSettings();
  } catch (err) { console.error('Failed to load algo config:', err); }
}

function renderWeightSliders() {
  document.getElementById('weightSliders').innerHTML = Object.entries(WEIGHT_CONFIG).map(([key, cfg]) => {
    const val = algoConfig[key] ?? DEFAULTS[key] ?? 1;
    return `<div class="algo-slider-group">
      <div class="algo-slider-header">
        <div class="algo-slider-label-row">
          <span class="algo-slider-label">${cfg.label}</span>
          <span class="info-btn">ℹ
            <div class="info-tooltip">
              <strong>${cfg.label}</strong>
              ${cfg.info}
              <div class="tip-example">💡 ${cfg.example}</div>
            </div>
          </span>
        </div>
        <span class="algo-slider-value" id="val-${key}">${val}</span>
      </div>
      <input type="range" min="${cfg.min}" max="${cfg.max}" step="${cfg.step}" value="${val}" oninput="updateSliderValue('${key}', this.value)">
      <div class="algo-slider-hint">${cfg.hint}</div>
    </div>`;
  }).join('');
}

function renderFeedSettings() {
  document.getElementById('feedSettings').innerHTML = Object.entries(SETTINGS_CONFIG).map(([key, cfg]) => {
    const val = algoConfig[key] ?? DEFAULTS[key];
    return `<div class="algo-number-group">
      <label>
        ${cfg.label}
        <span class="info-btn" style="vertical-align:middle;">ℹ
          <div class="info-tooltip">
            <strong>${cfg.label}</strong>
            ${cfg.info}
            <div class="tip-example">💡 ${cfg.example}</div>
          </div>
        </span>
      </label>
      <input type="number" min="${cfg.min}" max="${cfg.max}" value="${val}" onchange="updateSettingValue('${key}', this.value)">
      <div class="hint">${cfg.hint}</div>
    </div>`;
  }).join('');
}

function updateSliderValue(key, value) {
  document.getElementById(`val-${key}`).textContent = value;
  algoConfig[key] = parseFloat(value);
}
function updateSettingValue(key, value) { algoConfig[key] = parseFloat(value); }

async function saveAlgorithmConfig() {
  const btn = document.getElementById('saveAlgoBtn');
  btn.disabled = true; btn.innerHTML = '<span class="btn-icon">⏳</span> Saving...';
  try {
    await Promise.all(Object.entries(algoConfig).map(([key, value]) =>
      supabase.update('feed_algorithm_config', { value, updated_at: new Date().toISOString() }, 'key', key)
    ));
    showToast('✅ Algorithm saved! Takes effect on next feed load.', 'success');
  } catch (err) { showToast(`Save failed: ${err.message}`, 'error'); }
  finally { btn.disabled = false; btn.innerHTML = '<span class="btn-icon">💾</span> Save Changes'; }
}

async function resetAlgorithmConfig() {
  showConfirm('Reset Algorithm', 'Reset all weights to default values?', async () => {
    algoConfig = { ...DEFAULTS };
    renderWeightSliders(); renderFeedSettings();
    await saveAlgorithmConfig();
  });
}

// ========== Edit Metadata Modal ==========
async function openEditModal(videoId) {
  editVideoId = videoId;
  const video = allVideos.find(v => v.id === videoId);
  if (!video) return;

  document.getElementById('editCaption').value = video.caption || '';
  document.getElementById('editCaptionCount').textContent = (video.caption || '').length;
  document.getElementById('editCreatorName').value = video.creator_name || 'CaffeinaTv';

  // Listen for caption changes
  const capEl = document.getElementById('editCaption');
  capEl.oninput = () => { document.getElementById('editCaptionCount').textContent = capEl.value.length; };

  // Load existing tags for this video
  try {
    const vtags = await supabase.select('video_tags', `select=tag_id&video_id=eq.${videoId}`);
    editSelectedTags = new Set(vtags.map(vt => vt.tag_id));
  } catch (e) { editSelectedTags = new Set(); }

  renderEditTagSelector();
  document.getElementById('editModal').classList.remove('hidden');
}

function closeEditModal(event) {
  if (event && event.target !== event.currentTarget) return;
  document.getElementById('editModal').classList.add('hidden');
  editVideoId = null;
  editSelectedTags.clear();
}

function renderEditTagSelector() {
  const container = document.getElementById('editTagSelector');
  container.innerHTML = allTags.map(tag => `
    <span class="tag-chip ${editSelectedTags.has(tag.id) ? 'selected' : ''}"
          onclick="toggleEditTag(${tag.id})">
      #${tag.name}
    </span>
  `).join('');
}

function toggleEditTag(id) {
  if (editSelectedTags.has(id)) editSelectedTags.delete(id);
  else editSelectedTags.add(id);
  renderEditTagSelector();
}

async function saveEditedMetadata() {
  if (!editVideoId) return;
  const btn = document.getElementById('editSaveBtn');
  btn.disabled = true;
  btn.innerHTML = '<span class="btn-icon">⏳</span> Saving...';

  const caption = document.getElementById('editCaption').value.trim();
  const creatorName = document.getElementById('editCreatorName').value.trim();

  try {
    // Update video metadata
    await supabase.update('videos', {
      caption: caption || null,
      creator_name: creatorName || 'CaffeinaTv',
    }, 'id', editVideoId);

    // Update tags: delete old, insert new
    await supabase.remove('video_tags', 'video_id', editVideoId);
    if (editSelectedTags.size > 0) {
      await supabase.insert('video_tags', Array.from(editSelectedTags).map(tagId => ({
        video_id: editVideoId, tag_id: tagId
      })));
    }

    showToast('✅ Video updated!', 'success');
    closeEditModal();
    loadVideos(); // Refresh the grid
  } catch (err) {
    showToast(`Update failed: ${err.message}`, 'error');
  } finally {
    btn.disabled = false;
    btn.innerHTML = '<span class="btn-icon">💾</span> Save Changes';
  }
}

// ========== Video Preview Modal ==========
function openVideoModal(bunnyVideoId, caption, views, likes, comments) {
  const modal = document.getElementById('videoModal');
  const player = document.getElementById('modalPlayer');
  document.getElementById('modalCaption').textContent = caption;
  document.getElementById('modalMeta').innerHTML = `<span>👁️ ${formatCount(views)}</span><span>❤️ ${formatCount(likes)}</span><span>💬 ${formatCount(comments)}</span>`;

  // Bunny Stream delivers HLS — use direct mp4 fallback for browsers without native HLS
  const hlsUrl = `https://${CONFIG.bunny.cdnHostname}/${bunnyVideoId}/playlist.m3u8`;
  const mp4Url = `https://${CONFIG.bunny.cdnHostname}/${bunnyVideoId}/play_720p.mp4`;

  // Check if browser supports HLS natively (Safari does)
  if (player.canPlayType('application/vnd.apple.mpegurl')) {
    player.src = hlsUrl;
  } else {
    // Fallback to direct mp4 for Chrome/Firefox
    player.src = mp4Url;
  }

  modal.classList.remove('hidden');
  player.play().catch(() => { }); // autoplay may be blocked
}

function closeVideoModal(event) {
  if (event && event.target !== event.currentTarget) return;
  const modal = document.getElementById('videoModal');
  const player = document.getElementById('modalPlayer');
  player.pause();
  player.src = '';
  modal.classList.add('hidden');
}

// ========== Helpers ==========
function formatCount(n) {
  if (n >= 1000000) return (n / 1000000).toFixed(1) + 'M';
  if (n >= 1000) return (n / 1000).toFixed(1) + 'K';
  return n.toString();
}

function formatFileSize(bytes) {
  if (bytes >= 1073741824) return (bytes / 1073741824).toFixed(1) + ' GB';
  if (bytes >= 1048576) return (bytes / 1048576).toFixed(1) + ' MB';
  return (bytes / 1024).toFixed(0) + ' KB';
}

function timeAgo(dateStr) {
  if (!dateStr) return '—';
  const diff = Date.now() - new Date(dateStr).getTime();
  const mins = Math.floor(diff / 60000);
  if (mins < 60) return `${mins}m ago`;
  const hrs = Math.floor(mins / 60);
  if (hrs < 24) return `${hrs}h ago`;
  const days = Math.floor(hrs / 24);
  if (days < 30) return `${days}d ago`;
  return new Date(dateStr).toLocaleDateString();
}
