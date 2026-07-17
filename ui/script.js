// da_anims menu renderer. A self-contained port of da_dev's cursor-capable trie
// (ui/web/src/trie.js) — that one is wired into da_dev's KeyActions/msg.js and its HTML, so it is
// ported rather than extended.
//
// Two ways in, one highlight:
//   tap X    keyboard focus. Keys select, arrows move the caret, Enter fires, Escape closes.
//   hold X   cursor focus. The hold OPENS the menu and you then CLICK a row. Releasing X does not
//            select anything — you can let go, read the list, and change your mind.
//
// Hover and the keyboard caret are the same `.active` row, and hover is tracked in JS rather than
// left to CSS `:hover` so it can be CLEARED: pointing at nothing must look like nothing selected.
//
// Escape, or a click anywhere off the menu, closes without running a thing.

const hud = () => document.getElementById('anims-hud');

const HINT_CONFIGURE =
    'configure — ☆ favourite · click to hide · click a key to rebind · right-click a folder · ' +
    'drag the title to move (right-click it to reset)';

// The settings page. Reached from configure mode through a row that LOOKS like a folder, because
// that's what it behaves like — you drill into it and back out with the same arrow. It isn't a trie
// node though: these change how the menu behaves, not what's in it, so Lua has nothing to build and
// the page is rendered here from the settings block that rides along with every trie message.
// A setting is a boolean (`on`/`off` are what its two states are CALLED) or a cycle through
// `values`. Either way clicking the row advances it — no widgets, no sliders, one gesture.
const SETTINGS = [
    { name: 'theme',     label: 'Theme',
      values: [['desert', 'Desert'], ['snow', 'Snow'], ['forest', 'Forest'],
               ['lake', 'Lake'], ['blood', 'Blood'], ['old', 'Old']] },
    { name: 'size',      label: 'Size',
      values: [['small', 'Small'], ['medium', 'Medium'], ['large', 'Large'], ['huge', 'Huge']] },
    { name: 'hints',     label: 'Show hints',  on: 'shown',    off: 'hidden' },
    { name: 'longPress', label: 'Long press',  on: 'enabled',  off: 'disabled' },
    // With long press off there is only one gesture, so this stops being "tap vs hold" and is simply
    // which menu X opens. The label says so — see renderSettings.
    { name: 'swapPress', label: 'Tap opens',   on: 'cursor',   off: 'keyboard',
      soloLabel: 'X opens' },
];

const THEMES = ['desert', 'snow', 'forest', 'lake', 'blood', 'old'];
const SIZES  = ['small', 'medium', 'large', 'huge'];

// Applied on EVERY render, not just from the settings page: these are how the menu LOOKS everywhere,
// and the settings block rides along with every trie message. Both fall back to the default rather
// than leaving the menu unstyled, so a stale value in prefs is a shrug, not a broken menu.
function applyLook() {
    const theme = THEMES.includes(settings.theme) ? settings.theme : 'desert';
    THEMES.forEach(t => hud().classList.toggle('theme-' + t, t === theme));

    const size = SIZES.includes(settings.size) ? settings.size : 'small';
    SIZES.forEach(s => hud().classList.toggle('size-' + s, s === size));
}

let entries = [];        // every visible row, in render order, paired with what it runs
let activeIndex = -1;    // the highlighted row (hover OR keyboard caret), -1 for none
let menuStack = [];      // breadcrumb, so Backspace/left steps back up a level
let cursorMode = false;
let configureMode = false;
let capturing = null;    // configure mode: the row whose key we're waiting for the player to type
let settings = {};       // the player's settings block, as last sent by Lua
let pos = null;          // where they dragged the menu to, in viewport fractions (null = stylesheet)
let onSettingsPage = false;

function post(name, data) {
    fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data || {}),
    }).catch(() => {});
}

function close() {
    hud().classList.add('hidden');
    post('anims_close', {});
}

function highlight() {
    entries.forEach((e, i) => e.el.classList.toggle('active', i === activeIndex));
    if (activeIndex >= 0 && entries[activeIndex]) {
        entries[activeIndex].el.scrollIntoView({ block: 'nearest' });
    }
}

function select(index) {
    activeIndex = index;
    highlight();
}

function move(dir) {
    if (!entries.length) return;
    // From "nothing selected", down goes to the first row and up to the last.
    const from = activeIndex < 0 ? (dir > 0 ? -1 : 0) : activeIndex;
    select((from + dir + entries.length) % entries.length);
}

function runActive() {
    const entry = entries[activeIndex];
    if (entry) entry.run();
}

// ---- configure mode: rebinding a key ----
//
// Click a row's key and type the one you want. The next keystroke IS the answer, so nothing else is
// listening while a capture is open — no arrows, no shortcuts, no accidental Exit.
function hint() { return document.getElementById('anims-hint'); }

function endCapture() {
    if (!capturing) return;
    capturing.el.classList.remove('capturing');
    // Put the old key back; a successful rebind re-renders over this anyway.
    capturing.el.querySelector('.key').textContent = capturing.key || '·';
    capturing = null;
    hint().textContent = HINT_CONFIGURE;
}

function startCapture(entry) {
    endCapture();
    capturing = entry;
    entry.el.classList.add('capturing');
    entry.el.querySelector('.key').textContent = '…';
    hint().textContent = 'press a key · ⌫ reset to default · esc cancel';
}

function commitCapture(event) {
    const entry = capturing;
    const isTag = entry.kind === 'menu';

    if (event.key === 'Escape') return endCapture();

    // Reset to whatever the config asked for, which is NOT the same as "no key" — the pref is an
    // overlay, and removing it just lets the config's own key through again.
    let key;
    if (event.key === 'Backspace' || event.key === 'Delete') {
        key = null;
    } else if (event.key.length === 1 && event.key.trim()) {
        key = event.key.toLowerCase();
    } else {
        return;   // a modifier, a function key — ignore it and keep waiting
    }

    post(isTag ? 'anims_rekeyTag' : 'anims_rekey',
         isTag ? { tag: entry.name, key } : { id: entry.name, key, menu: entry.menu });
    endCapture();
}

function canGoBack() { return onSettingsPage || menuStack.length > 1; }

function goBack() {
    // Settings is a page, not a trie node — leaving it is a local re-render, not a walk back up the
    // menu stack (which hasn't moved).
    if (onSettingsPage) {
        onSettingsPage = false;
        post('anims_menu', { menu: menuStack[menuStack.length - 1] });
        return;
    }
    if (menuStack.length <= 1) return;
    menuStack.pop();
    post('anims_menu', { menu: menuStack[menuStack.length - 1] });
}

document.getElementById('anims-back').addEventListener('click', event => {
    // The title bar is not the row list — stop this reaching the off-menu-closes handler.
    event.stopPropagation();
    goBack();
});

// ---- dragging the menu (configure mode only) ----
//
// The title bar is the handle: it's the one strip of the menu with nothing clickable on it, so
// dragging can't be confused with picking something. Only in configure mode — the menu must not move
// under a player who is merely using it.
//
// The drag writes inline pixels as it goes and only converts to viewport fractions on release, which
// is what gets persisted. Lua doesn't echo the position back: the page has already moved itself, and
// a re-render mid-drag would fight the mouse.
(function initDrag() {
    const title = document.querySelector('.title');
    let from = null;

    title.addEventListener('mousedown', event => {
        if (!configureMode || event.button !== 0) return;
        if (event.target.closest('#anims-back')) return;   // the back arrow is a button, not a grip
        event.preventDefault();
        event.stopPropagation();   // don't let the off-menu-closes handler see this

        const r = hud().getBoundingClientRect();
        from = {
            mouseX: event.clientX,
            mouseY: event.clientY,
            left:   r.left,
            bottom: window.innerHeight - r.bottom,
        };
        hud().classList.add('dragging');
    });

    // On the DOCUMENT, not the title: the pointer routinely outruns a small element mid-drag, and a
    // listener on the handle would drop the drag the moment it did.
    document.addEventListener('mousemove', event => {
        if (!from) return;
        // Bottom-anchored, so dragging DOWN the screen decreases the offset — hence the flipped sign.
        hud().style.left   = (from.left + (event.clientX - from.mouseX)) + 'px';
        hud().style.bottom = (from.bottom - (event.clientY - from.mouseY)) + 'px';
        clampIntoView();
    });

    document.addEventListener('mouseup', () => {
        if (!from) return;
        from = null;
        hud().classList.remove('dragging');

        const r = hud().getBoundingClientRect();
        pos = {
            x: r.left / window.innerWidth,
            y: (window.innerHeight - r.bottom) / window.innerHeight,
        };
        post('anims_pos', pos);
    });

    // Right-click the title: back to the default spot.
    title.addEventListener('contextmenu', event => {
        if (!configureMode) return;
        event.preventDefault();
        event.stopPropagation();
        pos = null;
        applyPosition();
        clampIntoView();
        post('anims_pos', { reset: true });
    });
})();

function addRows(trieName, kind, rows, hiddenSet, favSet) {
    const list = document.getElementById('anims-list');
    if (!rows) return;

    rows.forEach(row => {
        // A submenu drills in and keeps the menu open; an option runs and closes it.
        const run = kind === 'menu'
            ? () => { menuStack.push(row.name); post('anims_menu', { menu: row.name }); }
            : () => { hud().classList.add('hidden'); post('anims_option', { menu: trieName, option: row.name }); };

        const el = document.createElement('div');
        el.className = `row ${kind}` + (row.key ? '' : ' nokey');
        // Star sits OUTSIDE the key, at the row's right edge. It's rendered on every row — a folder's
        // is just made invisible — so the key column lines up whether or not a row can be starred.
        // Outside configure mode, CSS drops the star entirely.
        el.innerHTML =
            `<span class="label"></span><span class="key"></span><span class="star"></span>`;
        // textContent, not innerHTML: a scenario label is author-supplied and must never be able
        // to inject markup into the menu.
        el.querySelector('.label').textContent = row.label || row.name;
        el.querySelector('.key').textContent = row.key || '·';

        // Only configure mode is ever sent the hidden set, and only it renders a hidden row at all.
        if (hiddenSet && hiddenSet[row.name]) el.classList.add('hidden-pref');

        // Favouriting is for SCENARIOS, not folders: a folder in Favorites would just be the folder
        // it already is, one level shallower.
        //
        // And not for the in-scenario menu at all — those rows are fidgets and transitions of the run
        // you're in, with nowhere to appear (Favorites is built from scenario ids). Lua says so by
        // sending no favourites set, so the ABSENCE of favSet is what withdraws the star; a row that
        // can't be favourited must not wear an affordance saying it can.
        const starEl = el.querySelector('.star');
        const starred = kind === 'option' && !!(favSet && favSet[row.name]);
        if (kind === 'option' && favSet) {
            el.classList.add('starrable');
            if (starred) el.classList.add('starred');
            starEl.textContent = starred ? '★' : '☆';

            starEl.addEventListener('click', event => {
                if (!configureMode) return;
                // stopPropagation, or the row's own click would hide the row as well as star it.
                event.stopPropagation();
                post('anims_favorite', { id: row.name, on: !el.classList.contains('starred') });
            });
        }

        const index = entries.length;
        el.addEventListener('mouseenter', () => select(index));
        // Off the row — including into the gaps and padding of the menu itself — is no selection.
        el.addEventListener('mouseleave', () => { if (activeIndex === index) select(-1); });
        const toggleHidden = () => {
            const on = !el.classList.contains('hidden-pref');
            post(kind === 'menu' ? 'anims_hideTag' : 'anims_hide',
                 kind === 'menu' ? { tag: row.name, on } : { id: row.name, on });
            el.classList.toggle('hidden-pref');
        };

        el.addEventListener('click', () => {
            // Configure mode: clicking an OPTION hides it instead of playing it. A folder still
            // drills in, or the options nested inside it would be unreachable — the only way to
            // configure them would be to not hide the folder. Hiding a whole folder is the
            // right-click below.
            if (configureMode && kind === 'option') return toggleHidden();
            run();
        });

        el.addEventListener('contextmenu', event => {
            if (!configureMode) return;
            event.preventDefault();
            toggleHidden();
        });

        // The key itself is the rebind affordance: click it, type the new one. stopPropagation, or
        // the row's own click would hide the row instead.
        el.querySelector('.key').addEventListener('click', event => {
            if (!configureMode) return;
            event.stopPropagation();
            startCapture(entries[index]);
        });

        list.appendChild(el);
        // `menu` rides along so a rekey can say WHICH folder it happened in — the same scenario is
        // in its home tag and in Favorites, with a key in each.
        entries.push({ name: row.name, key: row.key, kind, el, run, menu: trieName });
    });
}

// The cursor is parked by Lua now (CURSOR_PARK in menu_cl_ctl), just under the menu's bottom edge.
// This used to measure the first row after layout and post the coordinates back, because the menu's
// TOP edge moves with the row count — but the round-trip was visible: the pointer appeared, then
// jumped. The bottom edge doesn't move, so there's nothing left to measure.

// A synthetic row. It isn't in the trie and never reaches Lua — clicking it just switches the view.
function addSettingsRow() {
    const list = document.getElementById('anims-list');
    const el = document.createElement('div');
    el.className = 'row menu nokey';
    // Carries the (invisible) star span like every other folder row, so its key lines up with theirs.
    el.innerHTML = `<span class="label"></span><span class="key"></span><span class="star"></span>`;
    el.querySelector('.label').textContent = 'Settings';
    el.querySelector('.key').textContent = '·';

    const index = entries.length;
    el.addEventListener('mouseenter', () => select(index));
    el.addEventListener('mouseleave', () => { if (activeIndex === index) select(-1); });
    el.addEventListener('click', () => { onSettingsPage = true; renderSettings(); });

    list.appendChild(el);
    entries.push({ name: '__settings', key: null, kind: 'menu', el, run: () => {
        onSettingsPage = true;
        renderSettings();
    } });
}

// Each setting is a row whose "key" column shows its current value — the same shape as every other
// row, so it reads as part of the same menu rather than a form bolted on. Clicking toggles.
function renderSettings() {
    const list = document.getElementById('anims-list');
    list.innerHTML = '';
    entries = [];
    activeIndex = -1;
    capturing = null;

    document.getElementById('anims-title').textContent = 'Settings';
    document.getElementById('anims-back').classList.remove('hidden');
    hint().textContent = 'click to toggle · ‹ back';

    SETTINGS.forEach(def => {
        // A cycle advances to the next value and wraps; a boolean flips. Both are "the next state".
        let shown, next, lit;
        if (def.values) {
            const i = Math.max(0, def.values.findIndex(v => v[0] === settings[def.name]));
            shown = def.values[i][1];
            next  = def.values[(i + 1) % def.values.length][0];
            lit   = true;   // a cycle is never "off", so its value always reads as set
        } else {
            const value = !!settings[def.name];
            shown = value ? def.on : def.off;
            next  = !value;
            lit   = value;
        }

        const el = document.createElement('div');
        el.className = 'row option setting' + (lit ? ' on' : '');
        el.innerHTML = `<span class="label"></span><span class="key value"></span>`;
        // "Tap opens" is a lie once there's no hold to tell a tap from.
        el.querySelector('.label').textContent =
            (def.soloLabel && settings.longPress === false) ? def.soloLabel : def.label;
        el.querySelector('.value').textContent = shown;

        const index = entries.length;
        el.addEventListener('mouseenter', () => select(index));
        el.addEventListener('mouseleave', () => { if (activeIndex === index) select(-1); });

        const advance = () => {
            // Optimistic: apply locally so the row (and, for the theme, the whole menu) responds on
            // the click, then tell Lua. Its reply re-sends the trie, and `onSettingsPage` keeps us
            // here rather than snapping back to the menu behind.
            settings[def.name] = next;
            post('anims_setting', { name: def.name, value: next });
            renderSettings();
        };
        el.addEventListener('click', advance);

        list.appendChild(el);
        entries.push({ name: def.name, key: null, kind: 'setting', el, run: advance });
    });

    applyHints();
    applyLook();
    hud().classList.remove('hidden');
    requestAnimationFrame(clampIntoView);
}

// Hints are advice; a player who knows the menu can turn them off and get the space back.
function applyHints() {
    hud().classList.toggle('no-hints', settings.hints === false);
}

// ---- position ----
//
// Stored as FRACTIONS of the viewport (x from the left edge, y from the bottom), so the menu lands
// in the same relative spot at any resolution. Absent means "wherever the stylesheet puts it", which
// is what makes the default a default rather than a value copied into prefs on first run.
const EDGE = 8;   // px of breathing room the menu is never allowed to cross

function applyPosition() {
    const el = hud();
    if (!pos) {
        // Back to the stylesheet's anchors.
        el.style.left = '';
        el.style.bottom = '';
        return;
    }
    el.style.left   = (pos.x * 100) + 'vw';
    el.style.bottom = (pos.y * 100) + 'vh';
}

// The menu is bottom-anchored and grows UPWARD, so its height depends on the folder you're in: a
// position that fits the root can run off the top of the screen in a folder with thirty songs. This
// is the guard, and it runs on every render rather than only on drag — the offending folder is
// usually opened long after the drag that placed the menu.
//
// It corrects the DISPLAY, not the pref. The player's chosen spot is kept as they set it; a taller
// menu is just pushed down enough to fit, and the next small menu sits where they put it again.
function clampIntoView() {
    const el = hud();
    const r = el.getBoundingClientRect();
    const vw = window.innerWidth, vh = window.innerHeight;

    let left   = r.left;
    let bottom = vh - r.bottom;

    // Top edge first, then the bottom: with a menu taller than the screen the bottom clamp wins, so
    // the rows the player is reaching for stay reachable and the overflow goes off the top.
    if (r.height + bottom > vh - EDGE) bottom = Math.max(EDGE, vh - EDGE - r.height);
    if (bottom < EDGE) bottom = EDGE;

    if (left + r.width > vw - EDGE) left = vw - EDGE - r.width;
    if (left < EDGE) left = EDGE;

    el.style.left   = left + 'px';
    el.style.bottom = bottom + 'px';
}

function render(msg) {
    const trie = msg.trie;
    if (!trie) return;

    cursorMode = !!msg.cursor;
    configureMode = !!msg.configure;
    capturing = null;
    settings = msg.settings || {};
    pos = msg.pos || null;
    applyLook();
    applyPosition();
    hud().classList.toggle('configure', configureMode);
    hud().classList.toggle('keyboard', !cursorMode);
    // Stated as its own class rather than left as "not .keyboard": the key column keys off this, and
    // a session that is neither would silently inherit the cursor look.
    hud().classList.toggle('cursor', cursorMode);
    if (msg.fresh) { menuStack = [trie.name]; onSettingsPage = false; }

    // A setting we just toggled comes back as a fresh trie message. Stay on the page the player is
    // looking at instead of dumping them back to the menu behind it.
    if (onSettingsPage && configureMode) return renderSettings();

    document.getElementById('anims-list').innerHTML = '';
    entries = [];
    activeIndex = -1;

    // The node's LABEL, not its id: "Actions" and "Behind the Bar", never "animsRoot".
    document.getElementById('anims-title').textContent = trie.label || trie.name;
    // No arrow at the root: an affordance that does nothing is worse than no affordance.
    document.getElementById('anims-back').classList.toggle('hidden', !canGoBack());
    hint().textContent = configureMode
        ? HINT_CONFIGURE
        : (cursorMode ? 'click to select · ‹ or ⌫ back · esc close'
                      : '↑↓ move · ⏎ select · ⌫ back');

    // Folders first, then options — one list, one keyspace, one highlight.
    addRows(trie.name, 'menu', trie.submenus, msg.hiddenTags);
    addRows(trie.name, 'option', trie.options, msg.hidden, msg.favorites);

    // Settings hangs off the ROOT of a configure session only: it's a property of the menu as a
    // whole, not of the folder you happen to be standing in.
    if (configureMode && !canGoBack()) addSettingsRow();

    applyHints();
    hud().classList.remove('hidden');
    // After layout: the menu just changed height, and a tall folder can push it off the top.
    requestAnimationFrame(clampIntoView);
}

window.addEventListener('message', event => {
    const msg = event.data || {};
    if (msg.type !== 'anims_trie') return;

    if (msg.state === false) {
        hud().classList.add('hidden');
        return;
    }
    render(msg);
});

// Clicking off the menu closes it. In a cursor session this is the way out — the menu has the
// cursor and the game is deaf, so without it a player who opened the menu by accident would have to
// pick something to get rid of it. (`mousedown`, not `click`: it fires even when the press starts
// and ends on different elements.)
document.addEventListener('mousedown', event => {
    if (hud().classList.contains('hidden')) return;
    if (hud().contains(event.target)) return;
    close();
});

document.addEventListener('keydown', event => {
    if (hud().classList.contains('hidden')) return;

    // A rebind is open: the keystroke is the ANSWER, not a command. Nothing else may see it.
    if (capturing) { event.preventDefault(); commitCapture(event); return; }

    // Escape closes, and Backspace steps back up a level — from ANY session. Neither can run a
    // scenario, so neither has the problem that keeps the rest of the shortcuts off in a cursor
    // session, and going back is exactly what a player drilled two folders deep needs. (The back
    // arrow in the title does the same thing for the mouse.)
    if (event.key === 'Escape')    { event.preventDefault(); close();  return; }
    if (event.key === 'Backspace') { event.preventDefault(); goBack(); return; }

    // In configure mode rows aren't run, they're edited — the shortcuts below all either fire a
    // scenario or move a caret that a click-to-hide session doesn't have.
    if (configureMode) return;

    // A plain cursor session opens on a HELD X, and a letter shortcut here would let that held key
    // instantly fire the menu's own `x` row (Exit).
    if (cursorMode) return;

    switch (event.key) {
        case 'ArrowUp':   event.preventDefault(); move(-1); return;
        case 'ArrowDown': event.preventDefault(); move(1); return;
        case 'ArrowLeft':  event.preventDefault(); goBack(); return;   // Backspace: handled above
        case 'ArrowRight':
        case 'Enter':     event.preventDefault(); runActive(); return;
    }

    const key = event.key.toLowerCase();
    const hit = entries.find(e => (e.key || '').toLowerCase() === key);
    if (hit) {
        event.preventDefault();
        hit.run();
    }
});
