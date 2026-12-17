const { createClient } = supabase;
const sb = createClient(CONFIG.SUPABASE_URL, CONFIG.SUPABASE_ANON_KEY);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const fmtDate = s => { const [y, m, d] = s.split('-'); return +d + ' ' + MON[m - 1] + ' ' + y; };
const today = () => new Date().toLocaleDateString('sv-SE', { timeZone: 'Asia/Makassar' }); // YYYY-MM-DD (WITA)
const logoUrl = p => p ? sb.storage.from('logos').getPublicUrl(p).data.publicUrl : null;
const brand = () => `<img class="brand-img" src="${esc(CONFIG.BRAND_LOGO)}" alt="Bank Mandiri" onerror="this.outerHTML='<span class=logo-mark>M</span>'">`;
const configured = () => !CONFIG.SUPABASE_URL.startsWith('ISI_') && !CONFIG.SUPABASE_ANON_KEY.startsWith('ISI_');
