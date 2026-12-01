const ReadyByStore = {
  token() { return localStorage.getItem('readyby_token'); },

  setSession(token) { localStorage.setItem('readyby_token', token); },

  logout() {
    localStorage.removeItem('readyby_token');
    localStorage.removeItem('readyby_active_cart');
    localStorage.removeItem('readyby_checkout_payload');
    window.location.href = 'login.html';
  },

  async api(path, { method = 'GET', body } = {}) {
    const headers = { 'Content-Type': 'application/json' };
    if (this.token()) headers.Authorization = 'Bearer ' + this.token();
    const res = await fetch('/api' + path, {
      method, headers, body: body ? JSON.stringify(body) : undefined
    });
    const data = await res.json().catch(() => ({}));
    if (res.status === 401 && this.token()) { this.logout(); throw new Error('Session expired'); }
    if (!res.ok) throw new Error(data.message || 'Request failed');
    return data;
  },

  // Your own files in public/images, matched by cafeteria name
  cafeImage(name) {
    const key = String(name).toLowerCase().replace(/[^a-z0-9]/g, '');
    return { tapal: 'images/tapal.jpg', gritto: 'images/gritto.jpg',
             skydhaba: 'images/sky-dhaba.jpg', cafe2go: 'images/cafe2go.jpg' }[key] || '';
  },

  // Fills the header and returns the logged-in user (with balance)
  async syncHeader() {
    const me = await this.api('/auth/me');
    const balEl = document.getElementById('headerBalance');
    const nameEl = document.getElementById('headerUserName');
    const avatarEl = document.querySelector('.avatar-circle');
    if (balEl) balEl.textContent = `Balance: Rs ${me.balance}`;
    if (nameEl) nameEl.textContent = me.name.split(' ')[0];
    if (avatarEl && me.name) avatarEl.textContent = me.name.trim()[0].toUpperCase();
    return me;
  },

  // Staff header: cafeteria name and staff name
  async syncStaffHeader() {
    const c = await this.api('/staff/cafeteria');
    const pill = document.querySelector('.slot-pill');
    const name = document.querySelector('.nav-right .user-name');
    const avatarEl = document.querySelector('.avatar-circle');
    if (pill) pill.textContent = c.cafeteria_name;
    if (name) name.textContent = `${c.staff_name.split(' ')[0]} (Staff)`;
    if (avatarEl && c.staff_name) avatarEl.textContent = c.staff_name.trim()[0].toUpperCase();
    return c;
  }
};