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

let entries = [];        // every visible row, in render order, paired with what it runs
let activeIndex = -1;    // the highlighted row (hover OR keyboard caret), -1 for none
let menuStack = [];      // breadcrumb, so Backspace/left steps back up a level
let cursorMode = false;
let configureMode = false;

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

function goBack() {
    if (menuStack.length <= 1) return;
    menuStack.pop();
    post('anims_menu', { menu: menuStack[menuStack.length - 1] });
}

function addRows(trieName, kind, rows, hiddenSet) {
    const list = document.getElementById('anims-list');
    if (!rows) return;

    rows.forEach(row => {
        // A submenu drills in and keeps the menu open; an option runs and closes it.
        const run = kind === 'menu'
            ? () => { menuStack.push(row.name); post('anims_menu', { menu: row.name }); }
            : () => { hud().classList.add('hidden'); post('anims_option', { menu: trieName, option: row.name }); };

        const el = document.createElement('div');
        el.className = `row ${kind}` + (row.key ? '' : ' nokey');
        el.innerHTML = `<span class="label"></span><span class="key"></span>`;
        // textContent, not innerHTML: a scenario label is author-supplied and must never be able
        // to inject markup into the menu.
        el.querySelector('.label').textContent = row.label || row.name;
        el.querySelector('.key').textContent = row.key || '·';

        // Only configure mode is ever sent the hidden set, and only it renders a hidden row at all.
        if (hiddenSet && hiddenSet[row.name]) el.classList.add('hidden-pref');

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

        list.appendChild(el);
        entries.push({ name: row.name, key: row.key, kind, el, run });
    });
}

// Park the pointer just ABOVE the first row: at the menu, ready to sweep down it, but hovering
// nothing — so a cursor session opens with no row armed and letting go of X commits to nothing.
//
// Only the page can work this out. The menu is anchored bottom-right and sized to its content, so
// where its top edge lands depends on how many rows it has, which Lua doesn't know. Measured after
// layout (rAF), then handed back to Lua as fractions of the viewport, which is what
// SetCursorLocation wants.
function parkCursor() {
    requestAnimationFrame(() => {
        const first = entries[0] && entries[0].el;
        if (!first) return;

        const r = first.getBoundingClientRect();
        // 10px above the row's top edge lands in the title's divider gap — inside the menu, on
        // nothing clickable. Clamped so a menu near the top of the screen can't park off-screen.
        const y = Math.max(r.top - 10, 2);
        post('anims_cursor', {
            x: (r.left + r.width / 2) / window.innerWidth,
            y: y / window.innerHeight,
        });
    });
}

function render(msg) {
    const trie = msg.trie;
    if (!trie) return;

    cursorMode = !!msg.cursor;
    configureMode = !!msg.configure;
    if (msg.fresh) menuStack = [trie.name];

    document.getElementById('anims-list').innerHTML = '';
    entries = [];
    activeIndex = -1;

    // The node's LABEL, not its id: "Actions" and "Behind the Bar", never "animsRoot".
    document.getElementById('anims-title').textContent = trie.label || trie.name;
    document.getElementById('anims-hint').textContent = configureMode
        ? 'configure — click an action to hide · right-click a folder'
        : (cursorMode ? 'click to select · esc to close' : '↑↓ move · ⏎ select · ⌫ back');

    // Folders first, then options — one list, one keyspace, one highlight.
    addRows(trie.name, 'menu', trie.submenus, msg.hiddenTags);
    addRows(trie.name, 'option', trie.options, msg.hidden);

    hud().classList.remove('hidden');

    // Only on the OPEN. A drill-in re-render must not yank the pointer away from where the player
    // just put it — they clicked a folder, their hand is already there.
    if (cursorMode && msg.fresh) parkCursor();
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

    // Escape closes from either session. In a cursor session that is ALL that's honoured: X is
    // probably still held down as the menu opens, and a keyboard shortcut here would let the held
    // key instantly fire the menu's own `x` row (Exit).
    if (event.key === 'Escape') { event.preventDefault(); close(); return; }
    if (cursorMode) return;

    switch (event.key) {
        case 'ArrowUp':   event.preventDefault(); move(-1); return;
        case 'ArrowDown': event.preventDefault(); move(1); return;
        case 'ArrowLeft':
        case 'Backspace': event.preventDefault(); goBack(); return;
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
