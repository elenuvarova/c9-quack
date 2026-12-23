// Whole runs of the real build by a player who sees (tools/web_player.cjs), with a referee on
// every frame, and the rules that need staging: the quack's timings, the walls, the endings.
// Run from tools/web_play.cjs:  node tools/web_play.cjs <out-dir> run_skilled rules_quack ...
//   RUNS=N visits per run_* scenario (default 2)   VIDEO=1 films each page
//   FRAMES=1 keeps every frame's state; `node tools/web_runs.cjs <frames.json.gz> ...` judges
//   kept runs again after a change to the referee
// Each run_* writes <out-dir>/<scenario>/runs.json: the story of every run, what the referee
// counted and what broke.
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");
const { sleep } = require("./web_play.cjs");
const { D, Referee, MANNERS, play, keyboardHands } = require("./web_player.cjs");

const RUNS = Number(process.env.RUNS || 2);
const VIDEO = !!process.env.VIDEO;
const SHOTS = { "life lost": 3, level: 4, combo: 2, butterfly: 2, pushed: 2, "first feature": 1, "first cursor": 1, "first notification": 1, squeak: 1 };

// Title to title: start, play in `manner`, then the result, the name and the board.
// Returns what happened; `referee.broken` is empty when the run followed the design.
async function visit(s, manner, opts = {}) {
	const hands = opts.hands || keyboardHands(s);
	const taken = {};
	await s.until((x) => x.screen === "attract", 30, "the title");
	await sleep(600);
	await hands.hold(0, 0, true); await sleep(100); await hands.hold(0, 0, false);
	const begun = await s.until((x) => x.screen === "play", 3, "a run starts");
	const before = await s.state();
	const referee = await play(s, manner, { hands, seed: opts.seed, seconds: opts.seconds, until: opts.until,
		async onEvent(ev) {
			if (opts.quiet || !(ev.kind in SHOTS) || (taken[ev.kind] || 0) >= SHOTS[ev.kind]) return;
			taken[ev.kind] = (taken[ev.kind] || 0) + 1;
			await s.shot(`${opts.tag || ""}${ev.kind.replace(/ /g, "-")}-${ev.t}s`);
		} });
	const out = { manner: typeof manner === "string" ? manner : "custom", referee, cap: begun.run_cap, screens: [], today_before: before.today };
	const last = referee.prev || begun;
	Object.assign(out, { seconds: +last.elapsed.toFixed(1), level: last.level, lives: last.lives });
	if (opts.until) return out; // the scenario goes on with the run itself
	// ---- after the run
	let st = await s.until((x) => x.screen !== "play", 5, "the run is over");
	Object.assign(out, { cause: st.cause || "idle", score: st.screen === "attract" ? last.run_score : st.score, eaten: st.eaten });
	const t0 = Date.now();
	while (st.screen !== "attract" && Date.now() - t0 < 40000) {
		out.screens.push(st.screen);
		if (!opts.quiet) { await sleep(st.screen === "result" ? 1700 : 700); await s.shot(`${opts.tag || ""}${st.screen}`); } else await sleep(1700);
		if (st.screen === "name") {
			for (let i = 0; i < 3; i++) { await hands.hold(0, i === 1 ? -1 : 0, false); await sleep(120); await hands.hold(0, 0, false); await sleep(80); await hands.hold(0, 0, true); await sleep(90); await hands.hold(0, 0, false); await sleep(160); }
		} else { await hands.hold(0, 0, true); await sleep(90); await hands.hold(0, 0, false); }
		const from = st.screen;
		st = await s.until((x) => x.screen !== from, 20, `${from} moves on`);
		if (from === "name") out.name = st.name, out.rank = st.rank;
	}
	out.today_after = (await s.state()).today;
	return out;
}

function tell(s, i, v) {
	const lost = v.referee.events.filter((e) => e.kind === "life lost").map((e) => `${e.cause}@${e.t}`);
	const levels = v.referee.events.filter((e) => e.kind === "level").map((e) => e.t);
	const combos = v.referee.events.filter((e) => e.kind === "combo").length;
	console.log(`info ${s.name} #${i + 1} ${v.manner}: ${v.seconds} s, score ${v.score}, level ${v.level}, ends ${v.cause}; levels at ${levels.join(" ") || "-"}; lost ${lost.join(" ") || "-"}; combos ${combos}; rank ${v.rank || "-"}`);
}

function save(s, visits) {
	const rows = visits.map((v) => ({ manner: v.manner, cap: v.cap, seconds: v.seconds, score: v.score, level: v.level, lives: v.lives, cause: v.cause,
		screens: v.screens, name: v.name, rank: v.rank, eaten: v.eaten, events: v.referee.events, seen: v.referee.seen, broken: v.referee.broken,
		frames: v.referee.frames, fps_low: [...v.referee.fps].sort((a, b) => a - b)[Math.floor(v.referee.fps.length / 20)], most_on_screen: v.referee.maxOnScreen, size_seconds: v.referee.sizeTime.map((x) => +x.toFixed(1)) }));
	fs.writeFileSync(path.join(s.dir, "runs.json"), JSON.stringify(rows, null, 1));
	const v = visits[visits.length - 1];
	if (v.referee.kept.length) fs.writeFileSync(path.join(s.dir, `frames-${visits.length}.json.gz`), zlib.gzipSync(JSON.stringify(v.referee.kept)));
}

// RUNS visits in one page, one after another, as a booth gets them.
function runsOf(manner) {
	return async (open) => {
		const s = await open({ video: VIDEO });
		const visits = [];
		for (let i = 0; i < RUNS; i++) {
			const v = await visit(s, manner, { seed: i + 1, tag: `${i + 1}-` });
			visits.push(v); tell(s, i, v); save(s, visits);
			s.check(v.referee.broken.length === 0, `run ${i + 1} followed the design (${v.referee.frames} steps judged)`, v.referee.broken.slice(0, 4));
			s.check(v.cause === "idle" || v.screens[0] === "result", `run ${i + 1} ends on the result`, v.screens);
			s.check(v.seconds <= v.cap + 0.05, `run ${i + 1} is no longer than the cap`, [v.seconds, v.cap]);
			if (v.cause === "workday_over") s.check(v.seconds >= v.cap - 0.05, `run ${i + 1}: the clock ends it at the cap`, v.seconds);
			if (v.cause === "no_lives") s.check(v.referee.events.filter((e) => e.kind === "life lost").length >= 2, `run ${i + 1}: lives ran out`);
		}
		await s.close();
	};
}

const SCENARIOS = {};
for (const manner of Object.keys(MANNERS)) SCENARIOS["run_" + manner] = runsOf(manner);

module.exports = { SCENARIOS, LONG: Object.keys(SCENARIOS), visit, D };

if (require.main === module) {
	for (const file of process.argv.slice(2)) {
		const frames = JSON.parse(zlib.gunzipSync(fs.readFileSync(file))), r = new Referee(frames[0].run_cap);
		for (const f of frames) r.feed(f);
		console.log(`${r.broken.length ? "FAIL" : "PASS"} ${file}: ${r.frames} steps judged`, JSON.stringify(r.broken.slice(0, 5)));
	}
}
