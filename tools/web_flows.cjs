// A visitor's paths through the booth's screens, for tools/web_play.cjs (which runs them):
// loading and its failures, the title's three parts, the result, the name, the board, the day
// turning over, the operator menu from every screen, keyboard, gamepad and phone.
// Each scenario gets `open(opts)`, which loads the game in a fresh browser profile.
const { sleep } = require("./web_play.cjs");
const { PAD_INIT, padHands } = require("./web_player.cjs");

const DAY = 24 * 3600;
// scores.json with [name, score, seconds ago] records, and booth.cfg with the settings given.
const scoresFile = (rows) => JSON.stringify({ version: 1, entries: rows.map(([name, score, ago]) => ({ name, score, time: Math.floor(Date.now() / 1000) - (ago || 0) })) });
const boothFile = (o) => "[booth]\n\n" + Object.entries(o).map(([k, v]) => `${k}=${typeof v === "number" && Number.isInteger(v) ? v + ".0" : v}`).join("\n") + "\n";
const SHORT = { "booth.cfg": boothFile({ run_cap: 60 }) }; // the shortest run, for scenarios about what comes after it
const TEN = [["ANN", 990], ["BOB", 980], ["CAT", 970], ["DAN", 960], ["EVE", 950], ["FAY", 940], ["GUS", 930], ["HAL", 920], ["IDA", 910], ["JOE", 900]];
const FAST = 6;

// A run played badly and fast; stops on the first frame of the result (or wherever the run led).
// `then`: the clock's speed from the very frame the result comes up.
async function quickRun(s, then = 1) {
	await s.start();
	await s.speedAt("result", then);
	await s.speed(FAST);
	const keys = ["ArrowRight", "ArrowUp", "ArrowLeft", "ArrowDown"];
	const end = Date.now() + 40000;
	for (let i = 0; Date.now() < end; i++) {
		await s.down(keys[i % 4]);
		for (let t = 0; t < 6; t++) { await sleep(40); if ((await s.state()).screen !== "play") break; }
		await s.up(keys[i % 4]);
		if ((await s.state()).screen !== "play") break;
	}
	const st = await s.state();
	if (st.screen === "play") await s.speed(1);
	return st;
}
// Press the button once the screen takes it.
async function next(s, want) {
	const from = (await s.state()).screen;
	await sleep(from === "result" ? 1500 : 700);
	await s.press("Space");
	return s.until((x) => (want ? x.screen === want : x.screen !== from), 3, `${from} gives way${want ? " to " + want : ""}`);
}
async function toName(s) { await quickRun(s); return next(s, "name"); }
// Three presses, once the name screen takes the button (press_rest, 0.5 s).
async function saveName(s) { await sleep(650); for (let i = 0; i < 3; i++) { await s.press("Space"); await sleep(150); } }
async function openMenu(s) { await s.down("Escape"); await s.until((x) => x.menu, 4, "the menu opens"); await s.up("Escape"); await sleep(150); }

// Sticks the page for `long` ms, `after` ms after the loading screen says the build passed:
// what a slow phone does while the engine draws its first frames.
const STALL = ([after, long]) => {
	addEventListener("DOMContentLoaded", () => {
		const boot = document.getElementById("boot");
		new MutationObserver((_, o) => {
			if (boot.getAttribute("aria-busy") !== "false") return;
			o.disconnect();
			setTimeout(() => { const end = performance.now() + long; while (performance.now() < end) {} }, after);
		}).observe(boot, { attributes: true });
	});
};

const SCENARIOS = {
	// The loading screen leaves even when the page hitches during the duck's closing quack.
	// (?sim plays the loading screen without the engine.)
	async loading_stall(open) {
		for (const [after, long] of [[300, 700], [300, 1500], [0, 900], [520, 700]]) {
			const s = await open({ unready: true, query: "?sim=1.5", init: [[STALL, [after, long]]], size: "390x844" });
			await s.page.waitForSelector('#boot[aria-busy="false"]', { timeout: 20000 });
			const left = await s.page.waitForSelector("#boot", { state: "detached", timeout: 8000 }).then(() => true, () => false);
			s.check(left, `the loading screen leaves after a ${long} ms hitch ${after} ms into its ending`);
			await s.close();
		}
	},
};


// ---------------------------------------------------------------- loading
async function failures(open, labels) {
	const noWebgl = () => { const real = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (kind, ...a) { return kind === "webgl2" ? null : real.call(this, kind, ...a); }; };
	// The connection drops after the first megabyte.
	const breakOff = (ending) => { const real = window.fetch; window.fetch = async (url, ...a) => {
		const r = await real(url, ...a); if (!String(url).endsWith(ending)) return r;
		const from = r.body.getReader(); let sent = 0;
		return new Response(new ReadableStream({ async pull(c) { const { value, done } = await from.read(); if (done || sent > 1e6) return c.error(new TypeError("network error")); sent += value.length; c.enqueue(value); } }), { status: 200, headers: r.headers });
	}; };
	// The server never answers: nothing errors, the page has to notice by itself.
	const hang = (p) => p.route(/\/index\.(js|wasm|pck)$/, () => {});
	const only = (ext) => (p) => p.route("**/*." + ext, () => {});
	const soon = [() => { window.__stallSeconds = 3; }];
	const cases = [
		["engine script missing", { before: (p) => p.route("**/index.js", (r) => r.fulfill({ status: 404, body: "" })) }, "download broke off"],
		["engine script cut", { before: (p) => p.route("**/index.js", (r) => r.abort("connectionreset")) }, "download broke off"],
		["engine script stalls", { before: only("js"), init: [soon] }, "stopped moving"],
		["wasm missing", { before: (p) => p.route("**/*.wasm", (r) => r.fulfill({ status: 404, body: "" })) }, "download broke off"],
		["pck missing", { before: (p) => p.route("**/*.pck", (r) => r.fulfill({ status: 404, body: "" })) }, "download broke off"],
		["network cut", { before: (p) => p.route("**/*.wasm", (r) => r.abort("connectionreset")) }, "download broke off"],
		["wasm stalls", { before: only("wasm"), init: [soon] }, "stopped moving"],
		["pck stalls", { before: only("pck"), init: [soon] }, "stopped moving"],
		["all stalls on a phone", { before: hang, init: [soon], size: "844x390", touch: true }, "stopped moving"],
		["wasm breaks off", { init: [[breakOff, ".wasm"]] }, "download broke off"],
		["pck breaks off", { init: [[breakOff, ".pck"]] }, "download broke off"],
		["no WebGL 2", { init: [[noWebgl]] }, "WebGL 2"],
		["no WebGL 2 on a phone", { init: [[noWebgl]], size: "390x844", touch: true }, "WebGL 2"],
	];
	for (const [label, opts, says] of cases.filter(([l]) => labels.includes(l))) {
		const s = await open({ ...opts, unready: true });
		const failed = await s.page.waitForSelector("#boot.failed", { timeout: 15000 }).then(() => true, () => false);
		await sleep(2500); // the page is still drawing itself in when a quick failure comes
		// What a visitor can read: the message and the button must be on the screen, on a phone too.
		const seen = await s.page.evaluate(() => ["phase", "oops-text", "retry"].map((id) => { const e = document.getElementById(id); if (!e) return ""; const r = e.getBoundingClientRect(); return r.width && r.height && r.top >= 0 && r.bottom <= innerHeight ? e.textContent : ""; }));
		s.check(failed, `${label}: the page says it failed`, seen);
		s.check(seen[1].includes(says), `${label}: why, in plain words`, seen[1]);
		await s.shot(label.replace(/ /g, "-")).catch(() => console.log(`NOTE ${s.name}: no picture, WebKit takes none of a page still loading`));
		const again = seen[2] === "try again" && await Promise.all([s.page.waitForEvent("domcontentloaded", { timeout: 90000 }), s.page.click("#retry")]).then(() => true, () => false);
		s.check(again, `${label}: and a button that loads the page again`);
		await s.context.close(); // its console is meant to be red
	}
}

Object.assign(SCENARIOS, {
	// A file that does not arrive, a browser without WebGL 2: the page must say so and offer a way out.
	async loading_fail(open) { await failures(open, ["engine script missing", "engine script cut", "wasm missing", "pck missing", "network cut", "no WebGL 2", "no WebGL 2 on a phone"]); },
	async loading_hangs(open) { await failures(open, ["engine script stalls", "wasm stalls", "pck stalls", "all stalls on a phone"]); },
	// A line that goes quiet and then comes back: the game still starts, the message goes away.
	async loading_recovers(open) {
		let go; const held = new Promise((done) => { go = done; });
		const s = await open({ unready: true, init: [[() => { window.__stallSeconds = 3; }]], before: (p) => p.route("**/*.wasm", async (r) => { await held; await r.continue(); }) });
		s.check(await s.page.waitForSelector("#boot.failed", { timeout: 15000 }).then(() => true, () => false), "a quiet line is reported");
		go();
		await s.ready();
		s.check((await s.state()).screen === "attract", "and the game starts when the line comes back");
		await s.context.close(); // its console holds the stall it reported
	},
	async loading_breaks_off(open) { await failures(open, ["wasm breaks off", "pck breaks off"]); },

	// A slow line: the duck's walk follows the real download and never goes back.
	async loading_slow(open) {
		const s = await open({ unready: true, before: async (page, context) => {
			if (context.browser().browserType().name() !== "chromium") return;
			const cdp = await context.newCDPSession(page);
			await cdp.send("Network.enable");
			await cdp.send("Network.emulateNetworkConditions", { offline: false, latency: 60, downloadThroughput: 5e6, uploadThroughput: 1e6 });
		} });
		const seen = []; const t0 = Date.now(); let shot = false;
		while (Date.now() - t0 < 60000) {
			const pct = await s.page.evaluate(() => { const p = document.getElementById("pct"); return p ? parseInt(p.textContent, 10) : null; });
			if (pct === null) break;
			seen.push(pct);
			if (!shot && pct >= 45) { shot = true; await s.shot("half-way"); }
			await sleep(150);
		}
		s.check(seen.every((x, i) => i === 0 || x >= seen[i - 1]), "progress never goes back", [seen[0], seen[seen.length - 1]]);
		s.check(new Set(seen).size > 8, "progress moves in small steps", new Set(seen).size);
		await s.ready();
		s.check((await s.state()).screen === "attract", `the title comes after ${((Date.now() - t0) / 1000).toFixed(0)} s`);
		await s.close();
	},

	// ---------------------------------------------------------------- the title
	// Title 7 s, demo 8 s, and today's board 5 s only when someone has scored today.
	async attract_cycle(open) {
		for (const [label, files, want] of [
			["no scores", {}, { title: 7, demo: 15 }],
			["scores today", { "scores.json": scoresFile([["ELE", 31], ["BOB", 27, 60]]) }, { title: 7, demo: 15, board: 20 }],
			["only yesterday's", { "scores.json": scoresFile([["ELE", 31, DAY * 1.5]]) }, { title: 7, demo: 15 }],
		]) {
			const s = await open({ files });
			await s.speed(4);
			// A part ends somewhere between the last look at it and the first look at the next one.
			const ends = {}, unseen = {}; let last = "title", at = 0, looked = Date.now(); const t0 = Date.now();
			while (Date.now() - t0 < 12000) {
				const asked = Date.now(), st = await s.state();
				if (st.phase !== last) {
					if (ends[last] !== undefined) break; // one whole cycle seen
					ends[last] = +at.toFixed(1); unseen[last] = (Date.now() - looked) / 1000 * 4; last = st.phase;
					await s.speed(1); await sleep(250); await s.shot(`${label.replace(/\W+/g, "-")}-${last}`); await s.speed(4);
				}
				at = st.screen_time; looked = asked; await sleep(15);
			}
			const names = Object.keys(ends);
			s.check(JSON.stringify(names) === JSON.stringify(Object.keys(want)), `${label}: the title shows ${Object.keys(want).join(", ")}`, ends);
			s.check(names.every((n) => ends[n] <= want[n] + 0.1 && ends[n] + unseen[n] >= want[n] - 0.1), `${label}: each part lasts as designed`, ends);
			await s.close();
		}
	},

	// The button starts a run from the title, the demo and the board alike.
	async attract_start(open) {
		const s = await open({ files: { "scores.json": scoresFile([["ELE", 31]]) } });
		for (const phase of ["title", "demo", "board"]) {
			await s.speed(4); await s.until((x) => x.screen === "attract" && x.phase === phase, 12, "the " + phase); await s.speed(1);
			await sleep(700);
			await s.press("Space");
			const st = await s.until((x) => x.screen === "play", 1, `a press on the ${phase} starts a run`);
			await sleep(300);
			const now = await s.state();
			s.check(st.lives === 3 && now.run_score === 0 && now.quacks === 0 && !now.charging, `started from the ${phase}: a clean run, the press does not quack`, [now.lives, now.run_score, now.quacks]);
			await s.speed(FAST); await s.until((x) => x.screen === "attract", 8, "the unplayed run ends");
		}
		await s.close();
	},

	// ---------------------------------------------------------------- after a run
	async result_screen(open) {
		const s = await open({ files: SHORT });
		let st = await quickRun(s, 0.1); // ten times slower: the first second lasts ten
		s.check(st.screen === "result" && !st.takes_press, "the result comes up and does not take the button yet", [st.screen, st.takes_press]);
		await s.press("Space", 60); await sleep(150);
		s.check((await s.state()).screen === "result", "a press in the first second does not skip the score");
		st = await s.until((x) => x.takes_press, 15, "the result takes the button");
		s.check(st.screen_time >= 1 && st.screen_time < 1.6, "the prompt appears after about a second", +st.screen_time.toFixed(2));
		await s.shot("result"); await s.speed(1);
		s.check(st.score > 0 && st.eaten > 0, "score and stickers", { score: st.score, eaten: st.eaten });
		await s.press("Space"); await s.until((x) => x.screen === "name", 1, "a press goes on to the name");
		await s.speed(FAST); await s.until((x) => x.screen === "attract", 12, "back to the title"); await s.speed(1);
		// Again without touching anything: it moves on by itself.
		await quickRun(s); await s.until((x) => x.screen !== "result", 20, "the result to end"); let last = await s.lasted("result");
		s.check(Math.abs(last - 6) < 0.3, "left alone, the result lasts 6 s", +last.toFixed(2));
		await s.speed(FAST); await s.until((x) => x.screen === "attract", 12, "back to the title"); await s.speed(1);
		// Held through the end of the run: the score still shows for its whole time.
		await s.start(); await s.down("Space"); await s.speedAt("result", 1); await s.speed(FAST);
		for (let i = 0; i < 200; i++) { await s.press(i % 2 ? "ArrowLeft" : "ArrowRight", 150); if ((await s.state()).screen !== "play") break; }
		await s.until((x) => x.screen !== "result", 20, "the result to end"); last = await s.lasted("result");
		s.check(last > 5.5, "a button held since the run does not skip the score", +last.toFixed(2));
		await s.up("Space");
		await s.close();
	},

	// Letters: up and down with wrap and repeat, left and right with wrap, the button, the save.
	async name_letters(open) {
		const s = await open({ files: SHORT });
		let st = await toName(s);
		s.check(st.name === "AAA" && st.slot === 0, "starts at AAA, first letter", [st.name, st.slot]);
		await sleep(400); await s.shot("name-first");
		const tap = async (k) => { await s.press(k, 60); await sleep(70); return s.state(); };
		s.check((await tap("ArrowUp")).name === "BAA", "up: the next letter", (await s.state()).name);
		await tap("ArrowDown"); st = await tap("ArrowDown");
		s.check(st.name === "ZAA", "down from A: Z", st.name);
		st = await tap("ArrowRight"); s.check(st.slot === 1, "right: the second letter", st.slot);
		st = await tap("ArrowLeft"); s.check(st.slot === 0, "left: back", st.slot);
		st = await tap("ArrowLeft"); s.check(st.slot === 2, "left from the first letter: the last one", st.slot);
		await sleep(150); await s.shot("name-last");
		await tap("ArrowRight");
		await tap("ArrowDown"); // ZAA to YAA
		const from = (await s.state()).name[0]; await s.press("ArrowUp", 1000); await sleep(50);
		const moved = ((await s.state()).name.charCodeAt(0) - from.charCodeAt(0) + 26) % 26;
		s.check(moved >= 4 && moved <= 7, "up held for a second runs through the letters", moved);
		const first = (await s.state()).name[0];
		await s.press("Space"); await sleep(120); st = await s.state();
		s.check(st.screen === "name" && st.slot === 1, "the button goes to the next letter", st.slot);
		await tap("ArrowUp"); await s.press("Space"); await sleep(120); await tap("ArrowDown");
		await s.press("Space");
		st = await s.until((x) => x.screen === "board", 1, "the button on the last letter saves");
		s.check(st.name === first + "BZ" && st.rank === 1, "the board gets that name", [st.name, st.rank]);
		await sleep(800);
		const saved = JSON.parse((await s.files())["/userfs/godot/app_userdata/Quack/scores.json"] || '{"entries":[]}').entries;
		s.check(saved.length === 1 && saved[0].name === first + "BZ" && saved[0].score === st.score, "and the file has it", saved);
		await s.close();
	},

	// Nobody touches the name screen; then somebody never stops touching it.
	async name_timers(open) {
		const s = await open({ files: SHORT });
		let st = await toName(s); let last = st, warned = false;
		await s.speed(3);
		for (; st.screen === "name"; st = await s.state()) { last = st; if (!warned && st.name_left <= 4) { warned = true; await s.speed(1); await sleep(60); await s.shot("auto-save"); await s.speed(3); } await sleep(20); }
		s.check(Math.abs(last.screen_time - 15) < 0.6 && last.name_left <= 1, "a quiet name screen saves after 15 s", +last.screen_time.toFixed(1));
		s.check(st.screen === "board" && st.name === "AAA" && st.rank === 1, "with the letters shown", [st.screen, st.name, st.rank]);
		await s.speed(FAST); await s.until((x) => x.screen === "attract", 6, "back to the title"); await s.speed(1);
		await toName(s); await s.speed(FAST);
		for (st = await s.state(); st.screen === "name"; st = await s.state()) { last = st; await s.press("ArrowUp", 40); await sleep(40); }
		s.check(Math.abs(last.screen_time - 60) < 2.5, "a restless one saves after a minute", +last.screen_time.toFixed(1));
		await s.close();
	},

	async name_rude(open) {
		const s = await open({ files: SHORT });
		await toName(s); await sleep(650);
		await s.press("Space"); await sleep(120);
		for (let slot = 1; slot < 3; slot++) {
			for (let i = 0; i < 8; i++) { await s.press("ArrowDown", 40); await sleep(50); }
			if (slot === 1) { await s.press("Space"); await sleep(120); }
		}
		const typed = (await s.state()).name;
		await s.press("Space"); await s.until((x) => x.screen === "board", 1, "saved");
		await sleep(900); await s.shot("board");
		const saved = JSON.parse((await s.files())["/userfs/godot/app_userdata/Quack/scores.json"]).entries.map((e) => e.name);
		s.check(typed === "ASS" && saved.join() === "QCK", "a rude name is saved as QCK", [typed, saved]);
		await s.close();
	},

	// Ten better scores today: no name screen. Ten better ones yesterday: they do not count.
	async not_in_top_ten(open) {
		let s = await open({ files: { ...SHORT, "scores.json": scoresFile(TEN) } });
		await quickRun(s); await sleep(1300); await s.shot("result");
		let st = await next(s);
		s.check(st.screen === "board" && st.rank === 0 && st.today === 10, "a score below ten others goes straight to the board, unranked", [st.screen, st.rank, st.score]);
		await sleep(600); await s.shot("board");
		await s.close();
		s = await open({ files: { ...SHORT, "scores.json": scoresFile(TEN.map(([n, v]) => [n, v, DAY * 1.5])) } });
		await quickRun(s); st = await next(s);
		s.check(st.screen === "name", "yesterday's ten do not keep anyone off today's board", st.screen);
		await s.close();
	},

	// The board: the new line stands out, ties, how long it stays, and the next visitor's first press.
	async board_screen(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresFile([...TEN.slice(0, 6), ["TIE", 1], ["TIE", 1], ["LOW", 1]]) } });
		await toName(s); await saveName(s);
		let st = await s.until((x) => x.screen === "board", 2, "the board");
		s.check(st.rank === 7 && st.today === 10, "seventh of ten", [st.rank, st.today]);
		await sleep(400); await s.shot("board");
		let last = 0;
		for (; st.screen === "board"; st = await s.state()) { last = st.screen_time; await sleep(20); }
		s.check(Math.abs(last - 6) < 0.3 && st.screen === "attract", "left alone, the board lasts 6 s, then the title", +last.toFixed(2));
		await s.speed(4); await s.until((x) => x.phase === "board", 8, "the title's own board"); await s.speed(1); await sleep(300); await s.shot("title-board");
		// The next visitor walks up while the board of the one before is still showing.
		await quickRun(s); st = await next(s); if (st.screen === "name") await saveName(s);
		await s.until((x) => x.screen === "board", 2, "the board again");
		const t0 = Date.now(); let presses = 0;
		while ((await s.state()).screen !== "play" && Date.now() - t0 < 8000) { await s.press("Space", 80); presses += 1; await sleep(620); }
		s.check(presses <= 3, "the next visitor gets from the board into a run", { presses, seconds: +((Date.now() - t0) / 1000).toFixed(1) });
		await s.close();
	},

	// Midnight at the booth.
	async new_day(open) {
		const s = await open({ files: { ...SHORT, "scores.json": scoresFile([["ELE", 310], ["BOB", 270, 30]]) } });
		s.check((await s.state()).today === 2, "two scores today");
		await s.page.evaluate(() => window.__shift(26 * 3600 * 1000));
		await s.until((x) => x.today === 0, 4, "after midnight the day's board is empty");
		await s.speed(4); let board = false; const t0 = Date.now();
		while (Date.now() - t0 < 6000) { if ((await s.state()).phase === "board") board = true; await sleep(40); }
		await s.speed(1);
		s.check(!board, "and the title stops showing it");
		await toName(s); await saveName(s);
		const st = await s.until((x) => x.screen === "board", 2, "the board");
		s.check(st.rank === 1 && st.today === 1, "the first score of the new day is number one", [st.rank, st.today]);
		await sleep(400); await s.shot("board");
		await s.close();
	},

	// ---------------------------------------------------------------- the operator
	async operator_everywhere(open) {
		const s = await open({ files: SHORT });
		const look = async (screen) => {
			await openMenu(s);
			const a = await s.state(); await sleep(900); const b = await s.state();
			s.check(a.screen === screen && b.screen === screen && a.screen_time === b.screen_time && a.elapsed === b.elapsed, `the menu opens on ${screen} and stops its clock`, [a.screen, a.screen_time, b.screen_time]);
			await s.shot(screen);
			await s.press("Escape"); await sleep(250);
			const c = await s.state();
			s.check(!c.menu && c.screen === screen && c.screen_time > b.screen_time, `${screen} goes on after it`, [c.screen, c.menu]);
		};
		await look("attract");
		await s.start(); await look("play");
		await s.speed(FAST);
		for (let i = 0; i < 200 && (await s.state()).screen === "play"; i++) await s.press(i % 2 ? "ArrowLeft" : "ArrowRight", 150);
		await s.speed(1);
		await look("result"); await next(s, "name"); await look("name");
		for (let i = 0; i < 3; i++) { await s.press("Space"); await sleep(600); }
		await s.until((x) => x.screen === "board", 3, "the board"); await look("board");
		await s.close();
	},

	async operator_settings(open) {
		const s = await open({ files: { "scores.json": scoresFile([["ELE", 31], ["BOB", 27]]) } });
		await openMenu(s);
		const tap = async (k) => { await s.press(k, 60); await sleep(80); return s.state(); };
		let st;
		for (let i = 0; i < 10; i++) st = await tap("ArrowLeft");
		s.check(st.volume === 0, "volume goes down to 0 and stops", st.volume);
		for (let i = 0; i < 12; i++) st = await tap("ArrowRight");
		s.check(st.volume === 1, "and up to 100 % and stops", st.volume);
		await tap("ArrowLeft"); await tap("ArrowDown"); st = await tap("Space"); s.check(!st.music, "music off", st.music);
		await tap("ArrowDown"); st = await tap("ArrowLeft"); s.check(!st.shake, "screen shake off", st.shake);
		await tap("ArrowDown"); st = await tap("Space"); s.check(st.toggle_hold, "quack button: press to start, press to quack", st.toggle_hold);
		await s.shot("quack-button-row");
		await tap("ArrowDown"); st = await tap("ArrowLeft"); st = await tap("ArrowLeft"); s.check(st.run_cap === 60, "run length stops at 1:00", st.run_cap);
		for (let i = 0; i < 5; i++) st = await tap("ArrowRight");
		s.check(st.run_cap === 150, "and at 2:30", st.run_cap);
		st = await tap("ArrowDown"); s.check(st.item === 7, "a browser skips Display and Fullscreen", st.item);
		st = await tap("Space"); s.check(st.reset_armed && st.today === 2, "Reset scores asks again", [st.reset_armed, st.today]);
		await s.shot("reset-armed");
		await tap("ArrowDown"); st = await tap("ArrowUp"); s.check(!st.reset_armed && st.today === 2, "moving away forgets the first press", st.reset_armed);
		await tap("Space"); st = await tap("Space"); s.check(st.today === 0, "two presses clear the board", st.today);
		await tap("ArrowDown"); st = await tap("Space"); await sleep(300); st = await s.state();
		s.check(!st.menu && st.screen === "attract", "Close closes and starts nothing", [st.menu, st.screen]);
		await sleep(800); await s.reload(); st = await s.state();
		s.check(st.volume === 0.9 && !st.music && !st.shake && st.toggle_hold && st.run_cap === 150 && st.today === 0, "everything survives a reload", { volume: st.volume, music: st.music, shake: st.shake, toggle: st.toggle_hold, cap: st.run_cap, today: st.today });
		await s.start(); st = await s.state(); s.check(!st.music_on, "a run without music", st.music_on);
		await s.close();
	},

	// The operator walks off with the menu open.
	async operator_left(open) {
		const s = await open();
		await s.start(); await openMenu(s);
		const at = (await s.state()).elapsed, t0 = Date.now();
		await s.speed(FAST);
		await s.until((x) => !x.menu, 14, "a menu left alone closes");
		s.check(true, `a menu left alone closes after about ${Math.round((Date.now() - t0) / 1000 * FAST)} s of booth time`);
		await s.until((x) => x.elapsed > at, 3, "the run goes on");
		await s.close();
	},

	// "Press to start, press to quack" for players who cannot hold a button.
	async toggle_hold(open) {
		const s = await open({ files: { "booth.cfg": boothFile({ toggle_hold: true }) } });
		await s.start();
		await s.press("Space", 80); await sleep(300);
		let st = await s.state(); s.check(st.charging && !st.button && st.charge > 0.2, "one tap starts the charge, the button is up", [st.charging, st.button, +st.charge.toFixed(2)]);
		await sleep(300); await s.press("Space", 80); await sleep(100);
		st = await s.state(); s.check(!st.charging && st.quacks === 1, "the next tap quacks", [st.charging, st.quacks]);
		await sleep(400); await s.press("Space", 80); await sleep(2000);
		st = await s.state(); s.check(!st.charging && st.quacks === 2 && st.sfx.includes("squeak"), "forgotten, it squeaks", [st.quacks, st.sfx.slice(-3)]);
		await s.press("Space", 80); await sleep(200);
		st = await s.state(); s.check(st.charging, "and one tap charges again", st.charging);
		await s.close();
	},

	// ---------------------------------------------------------------- hands
	async every_key(open) {
		const s = await open();
		for (const k of ["Enter", "NumpadEnter", "KeyZ", "Space"]) {
			await sleep(600); await s.press(k); await s.until((x) => x.screen === "play", 1, `${k} starts a run`);
			s.check(true, `${k} starts a run`);
			await sleep(300);
			const before = (await s.state()).quacks; await s.press(k, 80); await sleep(120);
			s.check((await s.state()).quacks === before + 1, `${k} quacks`);
			if (k !== "Space") { await s.speed(FAST); await s.until((x) => x.screen === "attract", 25, "the title"); await s.speed(1); }
		}
		for (const [keys, x, y] of [[["ArrowLeft"], -1, 0], [["ArrowRight"], 1, 0], [["ArrowUp"], 0, -1], [["ArrowDown"], 0, 1], [["KeyA"], -1, 0], [["KeyD"], 1, 0], [["KeyW"], 0, -1], [["KeyS"], 0, 1],
			[["ArrowUp", "ArrowRight"], 1, -1], [["KeyS", "KeyA"], -1, 1], [["ArrowLeft", "ArrowRight"], 0, 0]]) {
			for (const k of keys) await s.down(k);
			await sleep(60); const a = await s.state(); // measured once every key is down
			await sleep(260); const b = await s.state();
			for (const k of keys) await s.up(k);
			const same = a.lives === b.lives && !(b.bump > 0);
			s.check(Math.sign(Math.round(b.move_x)) === x && Math.sign(Math.round(b.move_y)) === y && (!same || (Math.sign(Math.round(b.x - a.x)) === x && Math.sign(Math.round(b.y - a.y)) === y)), `${keys.join(" + ")} walks ${x}, ${y}`, [+(b.x - a.x).toFixed(1), +(b.y - a.y).toFixed(1)]);
			await sleep(60);
		}
		// Tab and a click must not take the keys away from the game.
		await s.press("Tab"); await s.down("ArrowRight"); await sleep(150);
		s.check((await s.state()).move_x > 0.5, "the arrows still work after Tab"); await s.up("ArrowRight");
		const menu = await s.page.evaluate(() => { const e = new MouseEvent("contextmenu", { bubbles: true, cancelable: true }); document.getElementById("canvas").dispatchEvent(e); return e.defaultPrevented; });
		s.check(menu, "a right click opens no browser menu over the game", menu);
		await s.close();
	},

	// A visitor who cannot wait presses while the loading screen is still up. The run must not start
	// behind it, and a button held through its end must not start one either.
	async loading_early(open) {
		for (const how of ["Space", "Enter", "pad"]) {
			const s = await open({ unready: true, init: how === "pad" ? [[PAD_INIT]] : [] });
			if (how === "pad") await s.page.evaluate(() => window.__pad.plug(true));
			const down = () => how === "pad" ? s.page.evaluate(() => window.__pad.set([0, 0], [0])) : s.down(how);
			const up = () => how === "pad" ? s.page.evaluate(() => window.__pad.set([0, 0], [])) : s.up(how);
			// Both answers in one breath: on a slow browser the loading screen can leave between two questions.
			const look = () => s.page.evaluate(() => ({ loading: !!document.getElementById("boot"), screen: window.__quack && window.__quack.screen }));
			let presses = 0, early = "attract", now = await look(); const t0 = Date.now();
			const watch = async () => { now = await look(); if (now.screen && now.screen !== "attract") early = now.screen; };
			// Taps until the engine is seen running behind the loading screen, then one long hold.
			if (how === "pad") presses = await s.page.evaluate(() => new Promise((ok) => { let n = 0; const id = setInterval(() => { n += 1; if (window.__quack) { clearInterval(id); window.__pad.set([0, 0], [0]); window.__held = { loading: !!document.getElementById("boot"), screen: window.__quack.screen }; ok(Math.ceil(n / 2)); } else window.__pad.set([0, 0], n % 2 ? [0] : []); }, 60); }));
			while (how !== "pad" && !now.screen && Date.now() - t0 < 90000) { await down(); await sleep(60); await up(); await sleep(60); presses += 1; await watch(); }
			// The page itself pushes the pad's button: a slow browser can take a second to pass it on.
			if (how === "pad") now = await s.page.evaluate(() => window.__held);
			else { await down(); await watch(); }
			s.check(now.loading && !!now.screen, `${how}: held while the loading screen is still up over the running game`, presses);
			while (now.loading && Date.now() - t0 < 90000) { if (how !== "pad") await s.down(how); await sleep(60); await watch(); }
			await s.ready(); await sleep(700);
			if (how !== "pad") await s.down(how); // the keyboard repeats a held key
			await sleep(300); await watch();
			s.check(early === "attract", `${how}: pressed and held while loading, no run starts`, early);
			await up(); await sleep(200);
			await down(); await sleep(100); await up();
			await s.until((x) => x.screen === "play", 2, `${how}: the next press starts a run`);
			s.check(true, `${how}: the next press starts a run`);
			await s.close();
		}
	},

	// A mouse on the title: a click anywhere starts a run, but not one meant for the operator menu.
	async title_click(open) {
		const s = await open();
		await s.until((x) => x.screen === "attract", 5, "the title"); await sleep(700);
		await openMenu(s);
		const before = await s.state();
		await s.page.mouse.click(640, 200); await sleep(300);
		let st = await s.state();
		s.check(st.menu && st.item === before.item && st.volume === before.volume && st.screen === "attract", "a click on the operator menu does nothing", [st.menu, st.item, st.screen]);
		await s.press("Escape"); await sleep(800);
		await s.page.mouse.click(640, 400, { button: "right" }); await sleep(300);
		s.check((await s.state()).screen === "attract", "a right click starts nothing");
		await s.page.mouse.click(640, 400, { delay: 80 });
		st = await s.until((x) => x.screen === "play", 2, "a click on the title starts a run");
		await sleep(400); st = await s.state();
		s.check(st.screen === "play" && !st.charging && st.quacks === 0, "a click on the title starts a clean run", [st.quacks, st.charging]);
		await s.page.mouse.click(640, 400, { delay: 80 }); await sleep(200);
		s.check((await s.state()).quacks === 0, "a click during a run does nothing");
		await s.press("Space", 80); await sleep(150);
		s.check((await s.state()).quacks === 1, "and Space quacks after it");
		await s.close();
	},

	// The browser's own shortcuts stay the browser's; the keys the game plays with stay the game's.
	async browser_keys(open) {
		const s = await open();
		// Asks the page itself: a key is the browser's when nothing on the page stopped it.
		const stopped = (init) => s.page.evaluate((i) => { const e = new KeyboardEvent("keydown", { bubbles: true, cancelable: true, ...i }); const c = document.getElementById("canvas"); c.dispatchEvent(e); c.dispatchEvent(new KeyboardEvent("keyup", { bubbles: true, ...i })); return e.defaultPrevented; }, init);
		for (const [label, init] of [["Ctrl+R", { code: "KeyR", key: "r", keyCode: 82, ctrlKey: true }], ["Cmd+R", { code: "KeyR", key: "r", keyCode: 82, metaKey: true }], ["Ctrl+plus", { code: "Equal", key: "+", keyCode: 187, ctrlKey: true }],
			["Ctrl+S", { code: "KeyS", key: "s", keyCode: 83, ctrlKey: true }], ["F5", { code: "F5", key: "F5", keyCode: 116 }], ["F11", { code: "F11", key: "F11", keyCode: 122 }], ["F12", { code: "F12", key: "F12", keyCode: 123 }]]) {
			s.check(!(await stopped(init)), `${label} is left to the browser`);
		}
		for (const [label, init] of [["Space", { code: "Space", key: " ", keyCode: 32 }], ["the down arrow", { code: "ArrowDown", key: "ArrowDown", keyCode: 40 }], ["Alt+left arrow", { code: "ArrowLeft", key: "ArrowLeft", keyCode: 37, altKey: true }], ["slash, which opens a search in Firefox", { code: "Slash", key: "/", keyCode: 191 }], ["Tab", { code: "Tab", key: "Tab", keyCode: 9 }]]) {
			s.check(await stopped(init), `${label} is not`);
		}
		await s.close();
	},

	async gamepad(open) {
		const s = await open({ init: [[PAD_INIT]], files: SHORT });
		await s.page.evaluate(() => window.__pad.plug(true)); await sleep(300);
		const set = (axes, buttons) => s.page.evaluate(([a, b]) => window.__pad.set(a, b), [axes, buttons]);
		const tap = async (b) => { await set([0, 0], [b]); await sleep(90); await set([0, 0], []); await sleep(60); };
		await sleep(500); await tap(0);
		await s.until((x) => x.screen === "play", 2, "A starts a run"); s.check(true, "A starts a run");
		await sleep(400);
		for (const [b, label] of [[0, "A"], [1, "B"], [2, "X"], [3, "Y"], [4, "left shoulder"], [5, "right shoulder"], [9, "Start"]]) {
			const before = (await s.state()).quacks; await tap(b); await sleep(280);
			s.check((await s.state()).quacks === before + 1, `${label} quacks`);
		}
		for (const [x, y] of [[1, 0], [-1, 0], [0, -1], [0, 1], [0.7, -0.7]]) {
			await set([x, y], []); await sleep(200); const st = await s.state();
			s.check(Math.abs(st.move_x - x) < 0.35 && Math.abs(st.move_y - y) < 0.35, `stick ${x}, ${y}`, [+st.move_x.toFixed(2), +st.move_y.toFixed(2)]);
		}
		for (const [b, x, y] of [[12, 0, -1], [13, 0, 1], [14, -1, 0], [15, 1, 0]]) { await set([0, 0], [b]); await sleep(160); const st = await s.state(); s.check(Math.round(st.move_x) === x && Math.round(st.move_y) === y, `D-pad ${x}, ${y}`, [st.move_x, st.move_y]); }
		await set([1, 0], []); await sleep(200); await s.page.evaluate(() => window.__pad.plug(false)); await sleep(500);
		s.check((await s.state()).move_x === 0, "pulled out with the stick pushed, the duck stops", (await s.state()).move_x);
		await s.page.evaluate(() => { window.__pad.set([0, 0], []); window.__pad.plug(true); }); await sleep(300); await set([-1, 0], []); await sleep(200);
		s.check((await s.state()).move_x < -0.5, "plugged back in, it walks", (await s.state()).move_x);
		const hands = padHands(s); await s.speed(FAST);
		for (let i = 0; i < 200 && (await s.state()).screen === "play"; i++) { await hands.hold(i % 2 ? 1 : -1, 0, false); await sleep(150); }
		await hands.letGo(); await s.speed(1);
		await sleep(1500); await tap(0); let st = await s.until((x) => x.screen === "name", 2, "the name, by pad");
		await sleep(600); await set([0, -1], []); await sleep(120); await set([0, 0], []); await sleep(80);
		s.check((await s.state()).name === "BAA", "the stick picks a letter", (await s.state()).name);
		for (let i = 0; i < 3; i++) { await tap(0); await sleep(150); }
		st = await s.until((x) => x.screen === "board", 2, "saved by pad"); s.check(st.name === "BAA" && st.rank === 1, "a whole visit by gamepad", [st.name, st.rank]);
		await s.close();
	},

	// ---------------------------------------------------------------- phones
	// The whole visit with two thumbs; what the title asks for; where a tap counts.
	async phone_visit(open) {
		const s = await open({ size: "844x390", touch: true, files: SHORT });
		if (!s.cdp) return s.close();
		const L = { x: 110, y: 280, id: 2 }, R = { x: 780, y: 280, id: 1 };
		const tapAt = async (p) => { await s.touches("touchStart", [p]); await sleep(110); await s.touches("touchEnd", []); await sleep(200); };
		await sleep(600); await s.shot("title");
		const starts = {};
		for (const x of [200, 422, 460, 700]) { await sleep(500); await tapAt({ x, y: 200, id: 5 }); starts[x] = (await s.state()).screen === "play"; if (starts[x]) { await s.speed(FAST); await s.until((y) => y.screen === "attract", 8, "the title"); await s.speed(1); } }
		s.check(Object.values(starts).every(Boolean), "a tap anywhere on the title starts a run", starts);
		await sleep(600); await tapAt(R); await s.until((x) => x.screen === "play", 2, "a run");
		await s.touches("touchStart", [L]); await s.touches("touchMove", [{ ...L, x: L.x + 50, y: L.y - 50 }]); await sleep(250);
		let st = await s.state(); s.check(st.move_x > 0 && st.move_y < 0, "the thumb walks on the diagonal", [st.move_x, st.move_y]);
		await s.shot("play");
		// Turned upright in the middle of a run, with a thumb on the stick.
		await s.page.setViewportSize({ width: 390, height: 844 }); await sleep(500); await s.shot("turned-upright");
		await s.touches("touchEnd", []); await sleep(200);
		st = await s.state(); s.check(st.screen === "play" && st.move_x === 0, "turning the phone keeps the run and drops the thumb", [st.screen, st.move_x]);
		await s.page.setViewportSize({ width: 844, height: 390 }); await sleep(400);
		await s.speed(FAST); let side = 1;
		while ((await s.state()).screen === "play") { await s.touches("touchStart", [L]); await s.touches("touchMove", [{ ...L, x: L.x + 60 * side }]); await sleep(300); await s.touches("touchEnd", []); side = -side; }
		await s.speed(1); await sleep(1500); await s.shot("result"); await tapAt(R);
		await s.until((x) => x.screen === "name", 2, "the name"); await sleep(600); await s.shot("name");
		await s.touches("touchStart", [L]); await s.touches("touchMove", [{ ...L, y: L.y - 55 }]); await sleep(120); await s.touches("touchEnd", []); await sleep(120);
		s.check((await s.state()).name === "BAA", "the thumb picks a letter", (await s.state()).name);
		for (let i = 0; i < 3; i++) await tapAt(R);
		st = await s.until((x) => x.screen === "board", 2, "saved by thumb"); await sleep(400); await s.shot("board");
		s.check(st.name === "BAA" && st.rank === 1, "a whole visit on a phone", [st.name, st.rank]);
		await s.close();
	},

	// The screen is kept awake once somebody has played, on a computer; a phone only in full screen.
	async wake_lock(open) {
		const fake = () => { window.__locks = 0; Object.defineProperty(navigator, "wakeLock", { configurable: true, value: { request: async () => { window.__locks += 1; const l = new EventTarget(); l.release = async () => { window.__locks -= 1; l.dispatchEvent(new Event("release")); }; return l; } } }); };
		for (const [label, touch, want] of [["computer", false, 1], ["phone", true, 0]]) {
			const s = await open({ query: "?sim=1", unready: true, touch, size: touch ? "844x390" : "1280x720", init: [[fake]] });
			const locks = () => s.page.evaluate(() => window.__locks);
			await sleep(800);
			s.check(await locks() === 0, `${label}: nothing is asked before anybody has touched it`, await locks());
			await s.page.keyboard.press("Space"); await s.page.keyboard.press("Space"); await sleep(300);
			s.check(await locks() === want, `${label}: ${want ? "one lock after a press" : "a phone may sleep"}`, await locks());
			await s.close();
		}
	},

	// Somebody with low vision can pinch the loading screen bigger; two thumbs on the game never zoom
	// it by accident; a page left zoomed can be pinched back.
	async zoom(open) {
		const s = await open({ size: "844x390", touch: true, query: "?sim=4&pad", unready: true });
		if (!s.cdp) return s.close();
		const scale = () => s.page.evaluate(() => Math.round(visualViewport.scale * 10) / 10);
		const pinch = async (factor) => { await s.cdp.send("Input.synthesizePinchGesture", { x: 200, y: 100, scaleFactor: factor, gestureSourceType: "touch" }); await sleep(700); };
		await sleep(300); await pinch(2);
		s.check(await scale() > 1.4, "the loading screen can be pinched bigger", await scale());
		await s.page.waitForSelector("#boot", { state: "detached", timeout: 90000 });
		await sleep(500); await pinch(0.5);
		s.check(await scale() === 1, "zoomed while loading: it pinches back over the controls", await scale());
		await sleep(300); await pinch(2);
		s.check(await scale() === 1, "two thumbs on the controls do not zoom", await scale());
		await s.close();
	},

	// The title and a run on other phones and a tablet, to look at; and how big the controls are.
	async touch_sizes(open) {
		for (const size of ["667x375", "736x414", "812x375", "390x844", "932x430", "1180x820", "820x1180"]) {
			// The iPhone SE has two device pixels to a CSS pixel, and so do the tablets; the other phones three.
			const s = await open({ size, touch: true, dpr: ["667x375", "1180x820", "820x1180"].includes(size) ? 2 : 3 });
			await sleep(400); await s.shot(size + "-title");
			const c = await s.page.evaluate(() => { const q = document.getElementById("qbtn").getBoundingClientRect(), k = document.getElementById("stick").getBoundingClientRect(), f = document.getElementById("canvas").getBoundingClientRect(); const over = (a) => Math.max(0, Math.min(a.right, f.right) - Math.max(a.left, f.left)) * Math.max(0, Math.min(a.bottom, f.bottom) - Math.max(a.top, f.top)) / (a.width * a.height); return { button: Math.round(q.width), stick: Math.round(k.width), button_over_field: +over(q).toFixed(2), stick_over_field: +over(k).toFixed(2), on_screen: [q, k].every((a) => a.left >= 0 && a.top >= 0 && a.right <= innerWidth && a.bottom <= innerHeight), unit: +(f.width / 320).toFixed(2) }; });
			s.check(c.on_screen && c.button >= 44 && c.stick >= 44, `${size}: stick and button are on the screen and big enough`, c);
			s.check(c.button_over_field === 0 && c.stick_over_field === 0, `${size}: and leave the field free`, [c.stick_over_field, c.button_over_field]);
			if (s.cdp) { const [w, h] = size.split("x").map(Number); await s.touches("touchStart", [{ x: w * 0.85, y: h * 0.8, id: 1 }]); await sleep(100); await s.touches("touchEnd", []); await sleep(2500); await s.shot(size + "-play"); }
			await s.close();
		}
	},

	// ---------------------------------------------------------------- interruptions
	async reloads(open) {
		const s = await open({ files: SHORT });
		await s.start(); await s.reload();
		s.check((await s.state()).screen === "attract", "a reload in the middle of a run comes back to the title");
		const st = await toName(s); await s.press("ArrowUp"); await sleep(300); await s.reload();
		console.log(`info ${s.name}: a reload on the name screen: score ${st.score} was ${(await s.state()).today ? "kept" : "lost"}`);
		s.check((await s.state()).screen === "attract", "a reload on the name screen comes back to the title");
		await s.close();
	},

	// LONG: ten minutes of the title with nobody there.
	async attract_long(open) {
		const s = await open({ files: { "scores.json": scoresFile(TEN) } });
		await s.speed(8); const rows = []; const t0 = Date.now();
		while (Date.now() - t0 < 75000) { const st = await s.state(); rows.push([st.objects, st.nodes]); if (st.screen !== "attract") break; await sleep(500); }
		const st = await s.state();
		s.check(st.screen === "attract" && st.screen_time > 420, "the title runs on by itself", Math.round(st.screen_time) + " s");
		const mid = rows.slice(10, 40).map((r) => r[0]), end = rows.slice(-30).map((r) => r[0]);
		s.check(Math.max(...end) <= Math.max(...mid) * 1.03, "and nothing piles up", [Math.max(...mid), Math.max(...end)]);
		await s.shot("after"); await s.close();
	},
});

module.exports = { SCENARIOS, LONG: ["attract_long"] };
