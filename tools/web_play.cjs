#!/usr/bin/env node
// Plays build/web in headless browsers (no window on screen) through scripted scenarios: keys,
// quick taps, lost focus, the operator menu, two thumbs on a phone. The game runs with --qa, so
// each step reads window.__quack (Main.qa_state) and checks the booth. Adapted from Busy Cat.
// Needs playwright-core on NODE_PATH (1.66 matches the cached browsers) and its browsers.
//
// Usage: node tools/web_play.cjs <out-dir> [scenario ...]        (no names = all but the long ones)
//   BROWSER=chromium|webkit|firefox   JOBS=N scenarios at once (default 4)
//   WEB_ROOT=<folder> plays another export than build/web
// Writes <out-dir>/<scenario>/NN-<label>.png, prints PASS/FAIL per check, exits 1 on any failure.
// The scenarios here are the booth's hard cases. A visitor's paths through the screens are in
// tools/web_flows.cjs, whole runs by a player who sees in tools/web_runs.cjs; all run from here.
const http = require("http");
const fs = require("fs");
const path = require("path");
const playwright = require("playwright-core");

const ROOT = process.env.WEB_ROOT ? path.resolve(process.env.WEB_ROOT) : path.resolve(__dirname, "..", "build", "web");
const BROWSER = process.env.BROWSER || "chromium";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png", ".txt": "text/plain" };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;

function serve() {
	const html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8").replace(/"args":\s*\[[^\]]*\]/, '"args":["--","--qa"]');
	const server = http.createServer((req, res) => {
		const url = decodeURIComponent(req.url.split("?")[0]);
		if (url === "/" || url === "/index.html") { res.writeHead(200, { "Content-Type": "text/html" }); res.end(html); return; }
		const full = path.join(ROOT, url.slice(1));
		if (!full.startsWith(ROOT) || !fs.existsSync(full)) { res.writeHead(404); res.end(); return; }
		res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" });
		fs.createReadStream(full).pipe(res);
	});
	return new Promise((r) => server.listen(0, "127.0.0.1", () => r(server)));
}

// The game's user:// folder in the browser: an IndexedDB the engine reads at start. `putFiles` sets
// it up before the game loads ({"scores.json": text}), `readFiles` tells what the game has saved.
const USER_DIR = "/userfs/godot/app_userdata/Quack";
const putFiles = new Function("files", `return new Promise((done, fail) => {
	const r = indexedDB.open("/userfs", 21);
	r.onupgradeneeded = () => r.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp", { unique: false });
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const tx = r.result.transaction("FILE_DATA", "readwrite"), store = tx.objectStore("FILE_DATA"), dir = "${USER_DIR}";
		for (let i = dir.indexOf("/", 9); ; i = dir.indexOf("/", i + 1)) {
			store.put({ timestamp: new Date(), mode: 16877 }, i < 0 ? dir : dir.slice(0, i));
			if (i < 0) break;
		}
		for (const [name, text] of Object.entries(files)) store.put({ timestamp: new Date(), mode: 33188, contents: new TextEncoder().encode(text) }, dir + "/" + name);
		tx.oncomplete = () => { r.result.close(); done(); };
	};
});`);
const readFiles = new Function(`return new Promise((done, fail) => {
	const r = indexedDB.open("/userfs"), out = {};
	r.onerror = () => fail(r.error);
	r.onsuccess = () => {
		const c = r.result.transaction("FILE_DATA").objectStore("FILE_DATA").openCursor();
		c.onsuccess = () => {
			if (!c.result) { r.result.close(); return done(out); }
			if (c.result.value.contents) out[c.result.key] = new TextDecoder().decode(c.result.value.contents);
			c.result.continue();
		};
	};
});`);

// One page with the game, plus the helpers every scenario uses.
async function session(browser, port, out, name, opts = {}) {
	const dir = path.join(out, name);
	fs.mkdirSync(dir, { recursive: true });
	const [w, h] = (opts.size || "1280x720").split("x").map(Number);
	const touch = !!opts.touch;
	const context = await browser.newContext({ viewport: { width: w, height: h }, hasTouch: touch,
		...(BROWSER === "firefox" ? {} : { isMobile: touch }), deviceScaleFactor: opts.dpr || (opts.dpr || (touch ? 3 : 1)),
		...(opts.video ? { recordVideo: { dir, size: { width: w, height: h } } } : {}), ...(opts.context || {}) });
	const page = await context.newPage();
	context.setDefaultNavigationTimeout(90000); // a busy Mac draws the game slowly in a headless browser
	// Lets a scenario ask what every AudioContext is doing.
	await page.addInitScript(() => {
		const all = [], Real = window.AudioContext;
		window.AudioContext = class extends Real { constructor(o) { super(o); all.push(this); } };
		window.__audio = () => all.map((c) => c.state);
	});
	// Every state the game reports, not only the one a scenario happens to ask for: the game sets
	// window.__quack once a frame, and a run's referee (tools/web_player.cjs) wants them all.
	await page.addInitScript(() => {
		let last, on = false, kept = [], stop = null;
		const times = {};
		Object.defineProperty(window, "__quack", { configurable: true, get: () => last,
			set: (v) => {
				last = v;
				if (v) times[v.screen] = v.screen_time;
				if (v && stop && v.screen === stop[0]) { window.__speed(stop[1]); stop = null; }
				if (on) { kept.push(v); if (kept.length > 9000) kept.shift(); }
			} });
		// On a busy Mac an answer from the page can take a second. So the page itself changes the
		// clock's speed on the frame a screen comes up, and keeps how long each screen lasted.
		window.__speedAt = (screen, k) => { stop = [screen, k]; };
		window.__times = times;
		window.__rec = (yes) => { on = yes; kept = []; };
		window.__frames = () => { const out = kept; kept = []; return out; };
	});
	// The game's clocks, so a 60-second timer need not take a minute to check (at most 8 times faster:
	// the engine takes no more than 8 steps a frame), and so midnight can come when a check wants it.
	await page.addInitScript(() => {
		const tick = performance.now.bind(performance), date = Date.now.bind(Date);
		let k = 1, from = 0, at = 0, shift = 0;
		performance.now = () => at + (tick() - from) * k;
		window.__speed = (next) => { const t = performance.now(); from = tick(); at = t; k = next; };
		Date.now = () => date() + shift;
		window.__shift = (ms) => { shift = ms; };
	});
	// Playwright's WebKit says 0 touch points even with hasTouch; a real iPhone says 5.
	if (touch) await page.addInitScript(() => { if (!navigator.maxTouchPoints) Object.defineProperty(navigator, "maxTouchPoints", { configurable: true, get: () => 5 }); });
	for (const [fn, arg] of opts.init || []) await page.addInitScript(fn, arg);
	const errors = [];
	page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
	page.on("pageerror", (e) => errors.push(String(e)));
	const ready = async () => {
		await page.waitForSelector("#boot", { timeout: 90000, state: "detached" });
		await page.waitForFunction(() => window.__quack, null, { timeout: 10000 });
	};
	if (opts.files) { await page.goto(`http://127.0.0.1:${port}/NOTICES.txt`); await page.evaluate(putFiles, opts.files); }
	if (opts.before) await opts.before(page, context);
	// A page under test for a hung download may never finish loading: do not wait for that.
	await page.goto(`http://127.0.0.1:${port}/${opts.query || ""}`, opts.unready ? { waitUntil: "domcontentloaded" } : {});
	if (!opts.unready) await ready();
	const cdp = touch && BROWSER === "chromium" ? await context.newCDPSession(page) : null;
	let shots = 0;
	const s = {
		page, context, dir, cdp, errors, ready, name, port, browser: BROWSER,
		state: () => page.evaluate(() => window.__quack),
		speed: (k) => page.evaluate((x) => window.__speed(x), k),
		speedAt: (screen, k) => page.evaluate(([w, x]) => window.__speedAt(w, x), [screen, k]),
		lasted: (screen) => page.evaluate((w) => window.__times[w], screen),
		files: () => page.evaluate(readFiles),
		record: (yes) => page.evaluate((y) => window.__rec(y), yes),
		frames: () => page.evaluate(() => window.__frames()),
		async shot(label) { shots += 1; await page.screenshot({ timeout: 20000, path: path.join(dir, `${String(shots).padStart(2, "0")}-${label}.png`) }); },
		check(ok, what, detail) {
			console.log(`${ok ? "PASS" : "FAIL"} ${name}: ${what}${detail === undefined ? "" : "  " + JSON.stringify(detail)}`);
			if (!ok) failures += 1;
		},
		async until(pred, seconds, what) {
			const end = Date.now() + seconds * 1000;
			let st = await s.state();
			while (!pred(st)) {
				if (Date.now() > end) { s.check(false, "timed out waiting: " + what, st); throw new Error("stopped"); }
				await sleep(40);
				st = await s.state();
			}
			return st;
		},
		down: (k) => page.keyboard.down(k),
		up: (k) => page.keyboard.up(k),
		async press(k, ms = 100) { await page.keyboard.down(k); await sleep(ms); await page.keyboard.up(k); },
		async start() { await sleep(500); await s.press("Space"); const st = await s.until((x) => x.screen === "play", 3, "a run starts"); await sleep(400); return st; },
		// Walks about and quacks until the run ends; ends it sooner by standing still at the end.
		async playOut(seconds = 110) {
			const end = Date.now() + seconds * 1000;
			const keys = ["ArrowRight", "ArrowUp", "ArrowLeft", "ArrowDown"];
			for (let i = 0; Date.now() < end; i++) {
				const st = await s.state();
				if (st.screen !== "play") return st;
				await s.down(keys[i % 4]);
				await s.press("Space", 200 + (i % 3) * 200);
				await sleep(350);
				await s.up(keys[i % 4]);
			}
			return s.state();
		},
		touches: (type, points) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: points.map((p) => ({ ...p, radiusX: 4, radiusY: 4, force: 1 })) }),
		async reload() { await page.reload(); await ready(); },
		async close() {
			await context.close();
			// Firefox says this when a reload interrupts the decoding of a sound; the page is gone by then.
			const real = errors.filter((e) => !(BROWSER === "firefox" && String(e).includes("InvalidStateError: Navigated away from page")));
			s.check(real.length === 0, "clean console", real.length ? real.slice(0, 3) : undefined);
		},
	};
	return s;
}

const SCENARIOS = {
	// The whole visit by keys: title, a run, the result, three letters, the board, title; then a reload.
	async full_loop(open) {
		const s = await open();
		s.check((await s.state()).screen === "attract", "starts on the title");
		await s.shot("title");
		let st = await s.start();
		s.check(st.lives === 3 && st.run_score === 0, "a run starts with three lives and no points", { lives: st.lives, score: st.run_score });
		await sleep(3000); await s.shot("play");
		await s.playOut();
		st = await s.until((x) => x.screen === "result", 3, "the result");
		await sleep(700); await s.shot("result");
		s.check(st.score > 0 && ["no_lives", "workday_over"].includes(st.cause), "the run ends with a score and a cause", { score: st.score, cause: st.cause });
		st = await s.until((x) => x.screen === "name", 8, "the name screen");
		await sleep(500);
		await s.press("ArrowUp"); await sleep(100); await s.press("Space"); await sleep(150);
		await s.press("ArrowDown"); await sleep(100); await s.press("Space"); await sleep(150);
		await s.shot("name");
		const typed = (await s.state()).name;
		s.check(typed !== "AAA", "arrows change the letters", typed);
		await s.press("Space");
		st = await s.until((x) => x.screen === "board", 3, "the board");
		s.check(st.rank === 1 && st.today === 1, "the first score of the day is number one", { rank: st.rank, today: st.today });
		await sleep(300); await s.shot("board");
		await s.until((x) => x.screen === "attract", 8, "back to the title");
		await sleep(500);
		await s.reload();
		st = await s.state();
		s.check(st.today === 1, "the score survives a reload", st.today);
		await s.close();
	},

	// Someone hammers the button without looking: nothing sticks, and the score still shows.
	async mash(open) {
		const s = await open();
		// The shortest run length, so the round fits in a minute and a half.
		await s.down("Escape"); await s.until((x) => x.menu, 4, "the menu"); await s.up("Escape");
		for (let i = 0; i < 4; i++) { await s.press("ArrowDown", 70); await sleep(90); }
		await s.press("ArrowLeft", 70); await sleep(100); await s.press("Escape"); await sleep(500);
		s.check((await s.state()).run_cap === 60, "run length set to 60 s");
		const seen = {}; let last = "", since = Date.now(), shortest = 1e9;
		const end = Date.now() + 115000;
		while (Date.now() < end && !(seen.board && last === "play")) {
			await s.press("Space", 30); await sleep(40);
			const now = (await s.state()).screen;
			if (now !== last) {
				if (last === "result") shortest = Math.min(shortest, Date.now() - since);
				seen[now] = true; last = now; since = Date.now();
			}
		}
		s.check(seen.play && seen.result && seen.board, "mashing goes round the whole booth", Object.keys(seen));
		s.check(shortest > 900, "mashing does not skip the score", shortest + " ms");
		await s.close();
	},

	// Walked away in the middle of a run, on the name screen, on every screen.
	async walk_away(open) {
		const s = await open();
		await s.start();
		const t0 = Date.now();
		let st = await s.until((x) => x.screen !== "play", 40, "an abandoned run ends");
		s.check(true, `an abandoned run ends (${st.screen}) after ${((Date.now() - t0) / 1000).toFixed(1)} s`);
		await s.until((x) => x.screen === "attract", 40, "an abandoned booth returns to the title");
		await s.close();
	},

	// A key held while the page loses focus: its key-up goes elsewhere.
	async focus_loss(open) {
		const s = await open();
		await s.start();
		for (const [k, held] of [["ArrowRight", (x) => x.move_x > 0.5], ["KeyA", (x) => x.move_x < -0.5], ["KeyZ", (x) => x.button], ["Enter", (x) => x.button], ["Space", (x) => x.button]]) {
			await s.down(k);
			await s.until(held, 2, k + " is heard");
			await s.page.evaluate(() => {
				window.__eat = (e) => { if (e.isTrusted) e.stopImmediatePropagation(); };
				window.dispatchEvent(new Event("blur"));
				window.addEventListener("keyup", window.__eat, true);
			});
			await s.up(k);
			await sleep(250);
			const st = await s.state();
			s.check(!held(st), `${k} is let go when the page loses focus`, { button: st.button, x: st.move_x });
			await s.page.evaluate(() => window.removeEventListener("keyup", window.__eat, true));
			await s.press(k, 60); await sleep(100); // clears a stuck key before the next one
			if ((await s.state()).screen !== "play") break;
		}
		await s.close();
	},

	// Taps that go down and up inside one frame.
	async quick_taps(open) {
		const s = await open();
		await s.start();
		const before = (await s.state()).quacks;
		for (let i = 0; i < 10; i++) {
			await s.page.evaluate(() => {
				const c = document.getElementById("canvas"), k = { code: "Space", key: " ", keyCode: 32, which: 32, bubbles: true, cancelable: true };
				c.dispatchEvent(new KeyboardEvent("keydown", k)); c.dispatchEvent(new KeyboardEvent("keyup", k));
			});
			await sleep(400); // past quack_cooldown (0.25 s)
		}
		const st = await s.state();
		s.check(st.quacks - before >= 10, "ten taps shorter than a frame give ten quacks", st.quacks - before);
		await s.close();
	},

	// Hold Esc on the title, change the run length, reload; then again in the middle of a run.
	async operator(open) {
		const s = await open();
		await s.down("Escape"); await sleep(1500);
		s.check(!(await s.state()).menu, "Esc for 1.5 s does nothing");
		await s.until((x) => x.menu, 2, "Esc for 2 s opens the menu");
		await s.up("Escape"); await sleep(200);
		await s.shot("menu");
		const cap = (await s.state()).run_cap;
		for (let i = 0; i < 4; i++) { await s.press("ArrowDown", 70); await sleep(90); }
		await s.press("ArrowRight", 70); await sleep(150);
		let st = await s.state();
		s.check(st.run_cap !== cap, "the arrows change the run length", [cap, st.run_cap]);
		const next = st.run_cap;
		await s.press("Escape"); await sleep(400);
		st = await s.state();
		s.check(!st.menu && st.screen === "attract", "Esc closes it and starts nothing", st.screen);
		await sleep(600); await s.reload();
		s.check((await s.state()).run_cap === next, "the setting survives a reload");
		await s.start();
		await s.down("Escape"); await s.until((x) => x.menu, 4, "the menu opens in a run"); await s.up("Escape");
		const at = (await s.state()).elapsed; await sleep(800);
		s.check((await s.state()).elapsed === at, "the run stands still under the menu", at);
		await s.shot("menu-in-run");
		await s.press("Escape");
		st = await s.until((x) => x.elapsed > at, 5, "the run moves again after the menu");
		s.check(st.screen === "play" && !st.menu, "the run goes on after it", [at, st.elapsed]);
		await s.close();
	},

	// The tab hides in the middle of a run: the sound stops with the game, and comes back.
	async hidden_tab(open) {
		const s = await open();
		await s.start();
		const hide = (hidden) => s.page.evaluate((h) => {
			Object.defineProperty(document, "hidden", { configurable: true, get: () => h });
			document.dispatchEvent(new Event("visibilitychange"));
		}, hidden);
		const audio = () => s.page.evaluate(() => window.__audio());
		await s.down("Space"); await s.until((x) => x.button, 2, "the button is heard");
		await hide(true); await sleep(400);
		s.check((await audio()).every((x) => x !== "running"), "a hidden tab is silent", await audio());
		s.check(!(await s.state()).button, "a hidden tab holds no button");
		await hide(false);
		const shown = Date.now(); // Firefox on a busy machine takes over half a second
		while (!(await audio()).some((x) => x === "running") && Date.now() - shown < 5000) await sleep(100);
		s.check((await audio()).some((x) => x === "running"), "the sound comes back", [await audio(), Date.now() - shown]);
		await s.up("Space");
		await s.close();
	},

	// The window changes size and the tab hides in the middle of a run.
	async resize(open) {
		const s = await open();
		await s.start();
		for (const [w, h] of [[640, 360], [1920, 1080], [500, 900], [1280, 720]]) {
			await s.page.setViewportSize({ width: w, height: h }); await sleep(400);
			const f = await s.page.evaluate(() => { const r = document.getElementById("canvas").getBoundingClientRect(); return { x: r.x, y: r.y, r: r.right, b: r.bottom, ratio: r.width / r.height }; });
			s.check(f.x >= 0 && f.y >= 0 && f.r <= w && f.b <= h && Math.abs(f.ratio - 16 / 9) < 0.01, `the field fits ${w}x${h}`, f);
			await s.shot(`${w}x${h}`);
		}
		const st = await s.state();
		await s.press("ArrowRight", 300);
		s.check((await s.state()).elapsed > st.elapsed, "the run goes on after resizing");
		await s.close();
	},

	// A phone held sideways: left thumb walks, right thumb quacks, both at once.
	async phone(open) {
		if (BROWSER !== "chromium") return;
		const s = await open({ size: "844x390", touch: true });
		await s.shot("title");
		const right = { x: 780, y: 300, id: 1 }, left = { x: 110, y: 290, id: 2 };
		await s.touches("touchStart", [right]); await sleep(120); await s.touches("touchEnd", []);
		await s.until((x) => x.screen === "play", 3, "a tap on the right starts a run");
		await sleep(500);
		await s.touches("touchStart", [left]);
		await s.touches("touchMove", [{ ...left, x: left.x + 60 }]);
		let st = await s.until((x) => x.move_x > 0.5, 2, "the left thumb walks");
		await s.touches("touchStart", [{ ...left, x: left.x + 60 }, right]);
		st = await s.until((x) => x.button && x.move_x > 0.5, 2, "both thumbs at once");
		await s.shot("two-thumbs");
		await s.touches("touchEnd", []); await sleep(250);
		st = await s.state();
		s.check(!st.button && st.move_x === 0, "thumbs up: nothing is held", { button: st.button, x: st.move_x });
		s.check(st.quacks >= 1, "letting go quacks", st.quacks);
		await s.page.setViewportSize({ width: 390, height: 844 }); await sleep(500);
		await s.shot("portrait");
		await s.close();
	},

	// LONG: many visits in a row, frame rate and object counts. Not in the default list.
	async many_runs(open) {
		const s = await open();
		const rows = [];
		const end = Date.now() + Number(process.env.SECONDS || 600) * 1000;
		while (Date.now() < end) {
			await s.press("Space", 60); await sleep(150);
			const st = await s.state();
			if (st.screen === "attract" && (!rows.length || Date.now() - rows[rows.length - 1].t > 5000)) {
				const heap = await s.page.evaluate(() => performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : 0);
				rows.push({ t: Date.now(), objects: st.objects, nodes: st.nodes, fps: st.fps, heap });
			}
		}
		console.log("info many_runs: " + rows.map((r) => `${r.objects}/${r.nodes}/${r.fps}fps/${r.heap}MB`).join(" "));
		const a = rows[Math.min(2, rows.length - 1)], b = rows[rows.length - 1];
		s.check(rows.length > 3 && b.objects <= a.objects * 1.03 && b.heap <= a.heap * 1.3 + 5, "objects and memory do not grow", { first: a, last: b });
		await s.close();
	},
};
const LONG = ["many_runs"];
module.exports = { session, serve, sleep, ROOT, BROWSER };
for (const file of ["./web_flows.cjs", "./web_runs.cjs"]) {
	if (!fs.existsSync(path.join(__dirname, file))) continue;
	const more = require(file);
	Object.assign(SCENARIOS, more.SCENARIOS);
	LONG.push(...(more.LONG || []));
}

async function main() {
	const out = process.argv[2];
	if (!out) { console.error("usage: node tools/web_play.cjs <out-dir> [scenario ...]"); process.exit(2); }
	const names = process.argv.length > 3 ? process.argv.slice(3) : Object.keys(SCENARIOS).filter((n) => !LONG.includes(n));
	const server = await serve();
	const args = BROWSER === "chromium" ? ["--use-angle=metal", "--autoplay-policy=no-user-gesture-required"] : [];
	const browser = await playwright[BROWSER].launch({ args });
	const queue = [...names];
	const worker = async () => {
		for (let n = queue.shift(); n; n = queue.shift()) {
			const t0 = Date.now();
			let s = null;
			try {
				if (!SCENARIOS[n]) throw new Error("unknown scenario");
				await SCENARIOS[n](async (opts) => (s = await session(browser, server.address().port, out, n, opts)));
			} catch (e) {
				console.log(`FAIL ${n}: ${e.message.split("\n")[0]}`); failures += 1;
				if (s) await s.context.close().catch(() => {});
			}
			console.log(`---- ${n} ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		}
	};
	await Promise.all(Array.from({ length: Number(process.env.JOBS || 4) }, worker));
	await browser.close();
	server.close();
	console.log(failures ? `${failures} check(s) failed in ${BROWSER}` : `all checks passed in ${BROWSER}`);
	process.exit(failures ? 1 : 0);
}

if (require.main === module) main().catch((e) => { console.error(e); process.exit(1); });
