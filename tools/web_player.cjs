// A player who sees, and a referee who watches every frame, for tools/web_runs.cjs.
// The game runs with --qa and reports what is on screen once a frame (Main.qa_state): the player
// reads it late, as a person would, and holds real keys; the referee compares each frame with the
// rules in docs/design.md. The numbers below are copied from the design on purpose: a rule the
// code breaks, or a tuning value that drifts from the document, shows up as a broken rule here.
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const D = {
	field: { x0: 0, y0: 12, x1: 320, y1: 180 }, centre: { x: 160, y: 96 },
	duckRadius: [7.5, 11, 14.5, 18], hurtRadius: [7, 9, 12, 15], duckSpeed: [72, 66, 60, 54], tall: 1.25,
	bugSpeed: { 1: 40, 2: 32, 4: 24 }, bugRadius: { 1: 4, 2: 6, 4: 8 },
	speed: { feature: 36, cursor: 45, notification: 30 }, radius: { feature: 6, cursor: 6, notification: 10 },
	openingTime: 8, openingSpeed: 0.6, speedupFrom: 5, speedupPer: 0.06, jitterDeg: 18,
	quackMin: 22, quackMax: 64, chargeTime: 1.0, overhold: 0.6, cooldown: 0.25, stun: 2.5,
	goalBase: 12, goalStep: 4, featurePenalty: 3, lives: 3, grace: 1.5, growthEase: 0.3, bumpTime: 0.5, bumpSpeed: 120,
	foodScale: 1.2, hazardScale: 0.8, comboMin: 2, cursorWarn: 0.6, despawn: 24,
	fromLevel: { bug: 1, feature: 2, cursor: 3, notification: 4 },
};
const TICK = 1 / 60;
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
const near = (a, b, e = 0.02) => Math.abs(a - b) <= e;

// ---------------------------------------------------------------- the referee
// Feed it every frame of a run in order. `broken` collects what did not follow the design,
// `seen` counts how often each rule had something to judge (a rule never met proves nothing),
// `events` is the run's story for the report.
class Referee {
	constructor(cap = 90) {
		this.cap = cap; this.broken = []; this.seen = {}; this.events = []; this.prev = null;
		this.groups = []; this.born = new Map(); this.lastQuack = -1; this.chargeFrom = null; this.firstSeen = false;
		this.frames = 0; this.maxOnScreen = 0; this.sizeTime = [0, 0, 0, 0]; this.fps = [];
	}
	count(rule, n = 1) { this.seen[rule] = (this.seen[rule] || 0) + n; }
	bad(rule, what, c, extra) {
		this.broken.push({ rule, what, t: c ? +c.elapsed.toFixed(3) : null, ...(extra || {}) });
	}
	event(c, kind, more) { this.events.push({ t: +c.elapsed.toFixed(2), kind, ...(more || {}) }); }

	feed(c) {
		if (c.screen !== "play" || c.elapsed === undefined || c.menu) { return; }
		const p = this.prev;
		if (p && c.elapsed < p.elapsed) { this.prev = null; return this.feed(c); } // a new run
		if (!p) { this.prev = c; this.start(c); return; }
		if (c.elapsed === p.elapsed) return; // a drawn frame without a step of the game
		this.frames += 1;
		const dt = c.elapsed - p.elapsed;
		const sfx = c.sfx_n - p.sfx_n > 0 ? c.sfx.slice(-Math.min(c.sfx_n - p.sfx_n, c.sfx.length)) : [];
		const heard = (name) => sfx.filter((x) => x === name).length;
		const had = new Map(p.drifters.map((d) => [d.id, d])), has = new Map(c.drifters.map((d) => [d.id, d]));
		const r = D.duckRadius[c.size], pr = D.duckRadius[p.size];
		this.sizeTime[c.size] += dt;
		this.maxOnScreen = Math.max(this.maxOnScreen, c.drifters.length);
		this.fps.push(c.fps);

		// ---- things only go one way
		if (c.lives > p.lives) this.bad("lives", "a life came back", c);
		if (c.level < p.level) this.bad("level", "the level went down", c);
		if (c.run_score < p.run_score) this.bad("score", "the score went down", c);
		if (c.elapsed > this.cap + 2 * TICK) this.bad("cap", `the run is ${c.elapsed.toFixed(2)} s long, the cap is ${this.cap}`, c);

		// ---- the duck: size, walls
		this.count("duck size matches level");
		if (c.size !== Math.min(c.level - 1, 3)) this.bad("size", `size ${c.size} at level ${c.level}`, c);
		if (!near(c.radius, r, 0.001)) this.bad("size", `radius ${c.radius} for size ${c.size}, design says ${r}`, c);
		if (c.goal !== D.goalBase + D.goalStep * (c.level - 1)) this.bad("goal", `goal ${c.goal} at level ${c.level}`, c);
		this.count("duck stays on the field");
		const e = 0.01;
		if (c.x < D.field.x0 + r - e || c.x > D.field.x1 - r + e || c.y < D.field.y0 + r * D.tall - e || c.y > D.field.y1 - r * D.tall + e)
			this.bad("walls", `the duck is at ${c.x.toFixed(1)}, ${c.y.toFixed(1)} with radius ${r}`, c);

		// ---- what left the screen this step, and why
		const gone = p.drifters.filter((d) => !has.has(d.id));
		const eaten = [], spoiled = [], popped = [];
		for (const d of gone) {
			const reach = d.kind === "bug" ? pr + d.r * D.foodScale : D.hurtRadius[p.size] + d.r * D.hazardScale;
			// The duck and the thing both moved inside the step: allow for that much.
			const slack = (Math.hypot(d.vx, d.vy) + D.bumpSpeed) * dt + 0.5 + (c.size > p.size ? r - pr : 0);
			const touching = dist(p, d) <= reach + slack;
			const after = { x: d.x + d.vx * dt, y: d.y + d.vy * dt }, m = D.despawn - 1.5;
			const outside = after.x < D.field.x0 - m || after.x > D.field.x1 + m || after.y < D.field.y0 - m || after.y > D.field.y1 + m;
			if (d.kind === "notification") { if (!outside) this.bad("despawn", "a notification vanished on the field", c, { d }); continue; }
			if (touching && !outside) (d.kind === "bug" ? eaten : d.kind === "feature" ? spoiled : popped).push(d);
			else if (!outside) this.bad("despawn", `a ${d.kind} vanished far from the duck and from the edge`, c, { d, duck: [p.x, p.y] });
		}

		// ---- the quack
		const quacks = c.quacks - p.quacks;
		let knockedNow = [];
		if (quacks > 0) {
			this.count("quack");
			const squeak = heard("squeak") > 0;
			const lo = squeak ? D.quackMin : D.quackMin + (D.quackMax - D.quackMin) * Math.min(1, p.charge);
			const hi = squeak ? D.quackMin : D.quackMin + (D.quackMax - D.quackMin) * Math.min(1, p.charge + dt / D.chargeTime);
			knockedNow = c.drifters.filter((d) => d.kind === "bug" && d.stun > D.stun - dt - 0.001);
			const move = 41 * dt + 0.6;
			for (const d of p.drifters) {
				if (d.kind !== "bug" || d.stun > 0) continue;
				const now = has.get(d.id), far = dist(p, d);
				if (!now) continue; // eaten in the same step
				if (far <= lo + d.r - move && !(now.stun > 0)) this.bad("quack reach", `a bug ${far.toFixed(1)} px away stayed in the air, the wave was at least ${lo.toFixed(1)} + ${d.r}`, c);
				if (far > hi + d.r + move && now.stun > D.stun - dt - 0.001) this.bad("quack reach", `a bug ${far.toFixed(1)} px away fell, the wave was at most ${hi.toFixed(1)} + ${d.r}`, c);
			}
			if (this.lastQuack >= 0 && c.elapsed - this.lastQuack < D.cooldown - 0.001) this.bad("cooldown", `two quacks ${(c.elapsed - this.lastQuack).toFixed(3)} s apart`, c);
			this.lastQuack = c.elapsed;
			const big = hi >= (D.quackMin + D.quackMax) / 2 && !squeak;
			if (!squeak && heard(big ? "quack_big" : "quack_small") + heard(big ? "quack_small" : "quack_big") === 0) this.bad("sound", "a quack without its sound", c, { sfx });
			if (squeak) this.count("squeak after holding too long");
			if (knockedNow.length && !heard("knock")) this.bad("sound", "bugs fell without the knock sound", c, { sfx });
			if (knockedNow.length >= D.comboMin) this.groups.push({ ids: new Set(knockedNow.map((d) => d.id)), size: knockedNow.length, eaten: 0, at: c.elapsed });
			this.event(c, squeak ? "squeak" : "quack", { radius: +hi.toFixed(0), knocked: knockedNow.length });
		}
		// A charge never lasts past full + overhold.
		if (c.charging && !p.charging) this.chargeFrom = p.elapsed;
		if (c.charging && this.chargeFrom !== null && c.elapsed - this.chargeFrom > D.chargeTime + D.overhold + 3 * TICK)
			this.bad("overhold", `charging for ${(c.elapsed - this.chargeFrom).toFixed(2)} s`, c);
		if (!c.charging) this.chargeFrom = null;
		if (c.charging && p.charging) {
			this.count("charge grows to full in one second");
			if (!near(c.charge, Math.min(1, p.charge + dt / D.chargeTime), 0.002)) this.bad("charge", `fill went ${p.charge.toFixed(3)} to ${c.charge.toFixed(3)} in ${dt.toFixed(3)} s`, c);
		}

		// ---- everything that flies
		for (const d of c.drifters) {
			const was = had.get(d.id);
			if (!was) { this.arrive(d, p, c, dt); continue; }
			if (d.vx !== was.vx || d.vy !== was.vy) this.bad("straight lines", `a ${d.kind} changed course`, c, { was, d });
			if (d.kind !== "bug" && d.stun > 0) this.bad("quack only knocks bugs", `a ${d.kind} was knocked down`, c);
			const speed = Math.hypot(d.vx, d.vy), went = dist(d, was);
			const still = Math.max(was.warn, was.stun, 0);
			let free = Math.max(0, dt - still);
			if (d.stun > was.stun) free = dt; // knocked inside this step: it may have flown part of it
			this.count(still > 0 ? "knocked or warned things stand still" : "flying things keep their speed");
			if (went > speed * free + 0.02) this.bad("drift", `a ${d.kind} went ${went.toFixed(2)} px in ${dt.toFixed(3)} s at ${speed.toFixed(1)} px/s (still for ${still.toFixed(2)})`, c);
			if (still <= 0 && !(d.stun > was.stun) && went < speed * dt - 0.02) this.bad("drift", `a ${d.kind} went only ${went.toFixed(2)} px in ${dt.toFixed(3)} s at ${speed.toFixed(1)} px/s`, c);
			if (was.stun > 0 && d.stun <= 0 && d.kind === "bug") this.count("a knocked bug wakes and flies on");
		}

		// ---- nothing may overlap the duck and be ignored (the frame is taken after the collisions)
		// A duck that went back to the centre or grew inside this step meets its neighbours in the next.
		const settled = c.lives === p.lives && c.size === p.size;
		// For a moment after growing, hazards still have to reach the smaller core.
		if (c.size > p.size) this.grownAt = c.elapsed;
		const eased = c.size > 0 && c.elapsed - (this.grownAt ?? -9) <= D.growthEase + 2 * dt;
		for (const d of settled ? c.drifters : []) {
			const far = dist(c, d);
			if (d.kind === "bug") { this.count("a touched bug is eaten"); if (far <= r + d.r * D.foodScale - 0.01) this.bad("eat", `a bug overlaps the duck (${far.toFixed(2)} px) and was not eaten`, c); continue; }
			const reach = D.hurtRadius[eased ? c.size - 1 : c.size] + d.r * D.hazardScale;
			if (far > reach - 0.01) continue;
			if (d.kind === "notification") { if (!(c.bump > 0)) this.bad("bump", "a notification overlaps the duck without a push", c); else this.count("notification overlap during a push"); }
			else if (d.kind === "cursor" && d.warn > 0) this.count("a cursor still warning does not hurt");
			else if (c.grace > 0) this.count("no harm while safe after a lost life");
			else this.bad("harm", `a ${d.kind} overlaps the duck's core (${far.toFixed(2)} px) and did nothing`, c);
		}

		// ---- combos: two or more from one quack, all eaten before any wakes
		let bonus = 0;
		for (const g of [...this.groups]) {
			for (const d of eaten) if (g.ids.has(d.id)) g.eaten += 1;
			if (g.eaten === g.size) {
				bonus += g.size; this.groups.splice(this.groups.indexOf(g), 1);
				this.count("combo"); this.event(c, "combo", { bugs: g.size });
				const word = g.size === 2 ? "DOUBLE FIX" : g.size === 3 ? "TRIPLE FIX" : `${g.size}x FIX`;
				if (!c.popups.some((w) => w.text === word)) this.bad("words", `a combo of ${g.size} without "${word}" on screen`, c, { popups: c.popups.map((w) => w.text) });
			} else if ([...g.ids].some((id) => has.has(id) && !(has.get(id).stun > 0))) {
				this.groups.splice(this.groups.indexOf(g), 1); this.count("combo lost: a bug woke"); this.event(c, "combo lost", { bugs: g.size, eaten: g.eaten });
			}
		}

		// ---- the score, the build bar, lives
		const points = eaten.reduce((n, d) => n + d.value, 0);
		for (const d of eaten) {
			this.count("bug eaten on touch"); this.event(c, "eat", { value: d.value, look: d.look });
			if (d.value !== 1 && d.value !== 2 && d.value !== 4) this.bad("value", `a bug worth ${d.value}`, c);
		}
		if (c.run_score - p.run_score !== points + bonus) this.bad("score", `the score rose by ${c.run_score - p.run_score}; eaten ${points}, combo ${bonus}`, c, { eaten: eaten.map((d) => d.value) });
		if (eaten.length !== heard("eat")) this.bad("sound", `${eaten.length} bug(s) eaten, ${heard("eat")} eat sound(s)`, c, { sfx });
		for (const d of eaten) if (!c.popups.some((w) => w.text === `+${d.value}`)) this.bad("words", `ate a bug worth ${d.value} without "+${d.value}" on screen`, c);

		// The bar: bugs fill it, a full bar is a level; a butterfly takes 3, or a life from an empty bar.
		let bar = p.bar, level = p.level, lostToBuild = 0, ups = 0;
		for (const d of eaten) { bar += d.value; const goal = D.goalBase + D.goalStep * (level - 1); if (bar >= goal) { bar -= goal; level += 1; ups += 1; } }
		const spoilFirst = { bar: p.bar, lost: 0 };
		for (const _ of spoiled) { if (bar === 0) lostToBuild += 1; else bar = Math.max(bar - D.featurePenalty, 0); }
		if (spoiled.length && eaten.length) this.count("bug and butterfly in one step (order unknown)");
		else if (c.bar !== bar || c.level !== level) this.bad("build bar", `bar ${p.bar} at level ${p.level} became ${c.bar} at level ${c.level}; the design gives ${bar} at level ${level}`, c, { eaten: eaten.map((d) => d.value), butterflies: spoiled.length });
		void spoilFirst;
		for (const _ of spoiled) {
			this.count("butterfly touched"); this.event(c, "butterfly", { bar_before: p.bar });
			if (!heard("feature")) this.bad("sound", "a butterfly without its sound", c, { sfx });
			if (!c.popups.some((w) => w.text === "THAT WAS A FEATURE")) this.bad("words", 'a butterfly without "THAT WAS A FEATURE"', c);
			if (p.grace > dt + 0.001) this.bad("grace", "a butterfly was touched while the duck was safe", c);
		}
		for (let i = 0; i < ups; i++) {
			this.count("level up"); this.event(c, "level", { level: p.level + i + 1 });
			if (!heard("build_passed")) this.bad("sound", "a level without its sound", c, { sfx });
			if (!c.popups.some((w) => w.text === "BUILD PASSED")) this.bad("words", 'a level without "BUILD PASSED"', c);
		}
		for (const d of popped) {
			this.count("cursor hit"); this.event(c, "cursor");
			if (d.warn > 0) this.bad("cursor warning", "a cursor hurt while it was still warning", c);
			if (p.grace > dt + 0.001) this.bad("grace", "a cursor hurt while the duck was safe", c);
		}
		const lost = p.lives - c.lives;
		if (!(spoiled.length && eaten.length) && lost !== popped.length + lostToBuild) this.bad("lives", `${lost} life lost; cursors ${popped.length}, butterflies on an empty bar ${lostToBuild}`, c);
		if (lost > 0) {
			this.count("life lost");
			if (lostToBuild) { this.count("butterfly on an empty bar costs a life"); if (!heard("build_failed")) this.bad("sound", "a failed build without its sound", c, { sfx }); if (!c.popups.some((w) => w.text === "BUILD FAILED -1 LIFE")) this.bad("words", 'a life lost to a butterfly without "BUILD FAILED -1 LIFE"', c); }
			if (popped.length) { if (!heard("hurt")) this.bad("sound", "a pop without its sound", c, { sfx }); if (!c.popups.some((w) => w.text === "CURSOR! -1 LIFE")) this.bad("words", 'a pop without "CURSOR! -1 LIFE"', c); }
			this.event(c, "life lost", { cause: popped.length ? "cursor" : "build_failed", left: c.lives });
			if (c.lives > 0) {
				if (dist(c, D.centre) > D.duckSpeed[0] * dt + 0.01) this.bad("respawn", `after a lost life the duck is at ${c.x.toFixed(1)}, ${c.y.toFixed(1)}, not in the centre`, c);
				if (c.grace < D.grace - dt - 0.001 || c.grace > D.grace + 0.001) this.bad("grace", `${c.grace.toFixed(2)} s of safety after a lost life, the design says ${D.grace}`, c);
				if (c.charging) this.bad("respawn", "still charging after a lost life", c);
			}
		} else {
			// ---- how far the duck may go in a step
			const went = dist(c, p), pushed = p.bump > 0 || c.bump > 0;
			// Growing next to a wall moves the duck in, charging or not.
			const grown = c.size > p.size ? Math.hypot(r - pr, (r - pr) * D.tall) : 0;
			this.count("duck never faster than its size allows");
			if (went > (pushed ? D.bumpSpeed : D.duckSpeed[p.size]) * dt + grown + 0.02)
				this.bad("speed", `the duck went ${went.toFixed(2)} px in ${dt.toFixed(3)} s at size ${p.size}${pushed ? " while pushed" : ""}`, c);
			if (p.charging && c.charging && !pushed) { this.count("duck stands while charging"); if (went > grown + 0.01) this.bad("charging", `the duck moved ${went.toFixed(2)} px while charging`, c); }
		}
		if (heard("notification")) {
			this.count("notification push"); this.event(c, "pushed");
			if (c.bump < D.bumpTime - dt - 0.001) this.bad("bump", `a push of ${c.bump.toFixed(2)} s, the design says ${D.bumpTime}`, c);
			if (c.charging) this.bad("bump", "a push left the charge going", c);
		}
		// Words stay on the screen and off the top strip.
		for (const w of c.popups) {
			this.count("words on screen");
			if (w.x - w.w / 2 < -0.5 || w.x + w.w / 2 > 320.5) this.count(`"${w.text.replace(/\d+/, "N")}" runs off the side`);
			if (w.y - 9 < D.field.y0 - 0.5) this.count(`"${w.text.replace(/\d+/, "N")}" rises over the top strip`);
		}
		this.prev = c;
	}

	start(c) {
		this.event(c, "start");
		if (c.lives !== D.lives) this.bad("start", `a run starts with ${c.lives} lives`, c);
		if (c.run_score !== 0 || c.level !== 1 || c.bar !== 0) this.bad("start", `a run starts with score ${c.run_score}, level ${c.level}, bar ${c.bar}`, c);
		if (c.elapsed < 0.2 && dist(c, D.centre) > D.duckSpeed[0] * c.elapsed + 0.01) this.bad("start", "the duck does not start in the centre", c);
	}

	// A new thing on screen: right kind for the level, right size and speed, from an edge.
	arrive(d, p, c, dt) {
		this.count(`${d.kind} arrives`);
		if (!this.born.has(d.kind)) { this.born.set(d.kind, c.elapsed); this.event(c, "first " + d.kind); }
		const speed = Math.hypot(d.vx, d.vy);
		if (D.fromLevel[d.kind] > c.level) this.bad("cast", `a ${d.kind} at level ${c.level}; the design brings it from level ${D.fromLevel[d.kind]}`, c);
		const base = d.kind === "bug" ? D.bugSpeed[d.value] : D.speed[d.kind];
		const wantR = d.kind === "bug" ? D.bugRadius[d.value] : D.radius[d.kind];
		if (!near(d.r, wantR, 0.001)) this.bad("cast", `a ${d.kind} of radius ${d.r}, the design says ${wantR}`, c);
		const opening = p.elapsed < D.openingTime, ok = [];
		for (const lvl of [p.level, c.level]) for (const open of [opening, c.elapsed < D.openingTime])
			ok.push(base * (open ? D.openingSpeed : 1) * (1 + D.speedupPer * Math.max(0, lvl - (D.speedupFrom - 1))));
		if (!ok.some((s) => near(speed, s, s * 0.002))) this.bad("speed of arrivals", `a ${d.kind} at ${speed.toFixed(2)} px/s at level ${c.level}, ${c.elapsed.toFixed(1)} s in; the design gives ${[...new Set(ok.map((s) => s.toFixed(2)))].join(" or ")}`, c);
		if (c.elapsed < D.openingTime) {
			this.count("opening: beetles only, none large");
			if (d.kind === "bug" && (d.look !== "beetle" || d.value > 2)) this.bad("opening", `a ${d.look} worth ${d.value} in the first ${D.openingTime} s`, c);
		}
		if (!this.firstSeen) {
			this.firstSeen = true; this.count("the first bug flies over the duck's spot");
			if (d.kind !== "bug" || d.value !== 1 || !near(d.y, D.centre.y, 0.01) || d.vy !== 0 || d.vx <= 0) this.bad("first bug", "the first arrival is not a small beetle straight across the centre", c, { d });
		}
		if (d.kind === "cursor") { this.count("cursor warns before it moves"); if (!(d.warn > D.cursorWarn - dt - 0.001)) this.bad("cursor warning", `a cursor arrived with ${d.warn.toFixed(2)} s of warning, the design says ${D.cursorWarn}`, c); }
		// From an edge, heading in, at most 18 degrees off straight.
		const back = { x: d.x - d.vx * dt, y: d.y - d.vy * dt }, m = d.r + 1;
		const edges = [[back.x - (D.field.x0 - m), 1, 0], [(D.field.x1 + m) - back.x, -1, 0], [back.y - (D.field.y0 - m), 0, 1], [(D.field.y1 + m) - back.y, 0, -1]];
		const from = edges.filter(([off]) => Math.abs(off) <= speed * dt + 0.05);
		if (!from.length) this.bad("arrivals", `a ${d.kind} appeared at ${d.x.toFixed(1)}, ${d.y.toFixed(1)}, not at an edge`, c);
		else if (!from.some(([, nx, ny]) => (d.vx * nx + d.vy * ny) / speed >= Math.cos((D.jitterDeg + 0.1) * Math.PI / 180))) this.bad("arrivals", `a ${d.kind} flies in more than ${D.jitterDeg} degrees off straight`, c);
	}
}

// ---------------------------------------------------------------- hands
// What presses: a keyboard, two thumbs on a phone, or a gamepad. All take a direction
// (-1, 0, 1 on each axis) and whether the button is down.
function keyboardHands(s, keys = { left: "ArrowLeft", right: "ArrowRight", up: "ArrowUp", down: "ArrowDown", quack: "Space" }) {
	const held = new Set();
	const set = async (name, down) => {
		if (down === held.has(name)) return;
		if (down) { held.add(name); await s.page.keyboard.down(keys[name]); } else { held.delete(name); await s.page.keyboard.up(keys[name]); }
	};
	return {
		async hold(x, y, quack) {
			await set("left", x < 0); await set("right", x > 0); await set("up", y < 0); await set("down", y > 0); await set("quack", quack);
		},
		async letGo() { for (const n of [...held]) await set(n, false); },
	};
}

// Left thumb drags a stick, right thumb presses QUACK (web/shell.src.html). Chromium only.
function touchHands(s, size) {
	const [w, h] = size;
	const left = { x: Math.round(w * 0.14), y: Math.round(h * 0.72), id: 2 }, right = { x: Math.round(w * 0.9), y: Math.round(h * 0.72), id: 1 };
	let stick = null, button = false;
	const send = async (type) => {
		const points = [];
		if (stick) points.push({ ...left, x: left.x + stick[0] * 60, y: left.y + stick[1] * 60 });
		if (button) points.push(right);
		await s.touches(type, points);
	};
	return {
		async hold(x, y, quack) {
			const want = x || y ? [x, y] : null;
			const moved = (want === null) !== (stick === null) || (want && (want[0] !== stick[0] || want[1] !== stick[1]));
			if (!moved && quack === button) return;
			if (want && !stick) { stick = [0, 0]; await send("touchStart"); stick = want; await send("touchMove"); }
			else if (!want && stick) { stick = null; await send(button ? "touchMove" : "touchEnd"); if (button) { button = false; await send("touchEnd"); button = true; await send("touchStart"); } }
			else if (want) { stick = want; await send("touchMove"); }
			if (quack !== button) { button = quack; await send(quack ? "touchStart" : (stick ? "touchEnd" : "touchEnd")); if (!quack && stick) { await send("touchStart"); await send("touchMove"); } }
		},
		async letGo() { stick = null; button = false; await s.touches("touchEnd", []); },
	};
}

// A gamepad the page believes in: put in place with PAD_INIT before the game loads.
const PAD_INIT = () => {
	const pad = { id: "Stand-in pad (STANDARD GAMEPAD)", index: 0, connected: false, mapping: "standard", timestamp: 0,
		axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0 })), vibrationActuator: null };
	navigator.getGamepads = () => (pad.connected ? [pad, null, null, null] : [null, null, null, null]);
	window.__pad = {
		plug(yes) {
			pad.connected = yes;
			const e = new Event(yes ? "gamepadconnected" : "gamepaddisconnected"); e.gamepad = pad; window.dispatchEvent(e);
		},
		set(axes, buttons) {
			pad.timestamp = performance.now();
			if (axes) pad.axes = axes.concat([0, 0]).slice(0, 4);
			for (let i = 0; i < pad.buttons.length; i++) { const on = (buttons || []).includes(i); pad.buttons[i] = { pressed: on, touched: on, value: on ? 1 : 0 }; }
		},
	};
};
// `how`: "stick" or "dpad" for walking; `button` is the standard-mapping index that quacks.
function padHands(s, how = "stick", button = 0) {
	let last = "";
	return {
		async hold(x, y, quack) {
			const key = `${x},${y},${quack}`;
			if (key === last) return;
			last = key;
			const buttons = quack ? [button] : [];
			if (how === "dpad") { if (y < 0) buttons.push(12); if (y > 0) buttons.push(13); if (x < 0) buttons.push(14); if (x > 0) buttons.push(15); }
			await s.page.evaluate(([a, b]) => window.__pad.set(a, b), [how === "stick" ? [x, y] : [0, 0], buttons]);
		},
		async letGo() { last = ""; await s.page.evaluate(() => window.__pad.set([0, 0], [])); },
	};
}

// ---------------------------------------------------------------- manners
// react: ms before what happens on screen reaches the hands. think: ms between changes of mind.
// lead: how well the player aims ahead of a moving thing (0 chases where it was, 1 meets it).
// fear: px at which a known hazard pushes the player away. notice: share of hazards noticed.
// knows: hazards known from the start; the rest are learnt by being hurt (a butterfly looks like food).
// quack: never | tap | charge | mash.
const MANNERS = {
	novice: { react: 380, think: 420, lead: 0, fear: 22, notice: 0.8, knows: [], treats: ["feature"], quack: "never" },
	casual: { react: 260, think: 280, lead: 0.4, fear: 26, notice: 0.85, knows: ["cursor", "notification"], treats: [], quack: "tap" },
	skilled: { react: 170, think: 140, lead: 0.9, fear: 30, notice: 1, knows: ["feature", "cursor", "notification"], treats: [], quack: "charge" },
	cautious: { react: 420, think: 520, lead: 0, fear: 42, notice: 0.95, knows: ["feature", "cursor", "notification"], treats: [], quack: "never", reach: 95 },
	masher: { react: 300, think: 550, random: true, quack: "mash" },
	glutton: { react: 200, think: 200, lead: 0.5, fear: 0, notice: 0, knows: [], treats: ["feature", "cursor", "notification"], quack: "never", stubborn: true },
};

function mulberry(a) { return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hash = (str) => { let n = 2166136261; for (const ch of String(str)) n = Math.imul(n ^ ch.charCodeAt(0), 16777619); return (n >>> 0) / 4294967296; };
const step8 = (vx, vy) => { const len = Math.hypot(vx, vy); if (len < 0.001) return [0, 0]; const a = Math.atan2(vy, vx), k = Math.round(a / (Math.PI / 4)); return [Math.round(Math.cos(k * Math.PI / 4)), Math.round(Math.sin(k * Math.PI / 4))]; };

// Plays the run on screen until it ends (or `opts.until(state)` says stop, or `opts.seconds` pass).
// Returns the referee with the run's story. `opts.hands` presses; `opts.onEvent(kind, state)` is
// called for lives, levels and the like so a scenario can take a picture.
async function play(s, manner, opts = {}) {
	const m = typeof manner === "string" ? MANNERS[manner] : manner;
	const hands = opts.hands || keyboardHands(s);
	const rng = mulberry(opts.seed || 1);
	const first = await s.state();
	const referee = opts.referee || new Referee(first.run_cap);
	const known = new Set(m.knows || []);
	const past = [];
	referee.kept = [];
	const take = (f) => { referee.feed(f); if (process.env.FRAMES) referee.kept.push(f); };
	let mind = [0, 0], thinkAt = 0, quackHeld = false, quackUntil = 0, restUntil = 0, told = 0, drainAt = 0;
	const t0 = Date.now(), endAt = t0 + (opts.seconds || 200) * 1000;
	await s.record(true);
	let st = first;
	while (Date.now() < endAt) {
		st = await s.state();
		const now = Date.now();
		if (st.screen !== "play" || (opts.until && opts.until(st))) break;
		if (st.menu) { await sleep(50); continue; }
		past.push({ t: now, st });
		while (past.length > 2 && past[1].t <= now - m.react) past.shift();
		const seen = past[0].st; // what the player has taken in by now
		if (now >= drainAt) {
			drainAt = now + 400;
			for (const f of await s.frames()) take(f);
			for (; told < referee.events.length; told++) {
				const ev = referee.events[told];
				// Hurt once, a player knows what did it.
				if (ev.kind === "butterfly") known.add("feature");
				if (ev.kind === "cursor") known.add("cursor");
				if (ev.kind === "pushed") known.add("notification");
				if (opts.onEvent) await opts.onEvent(ev, st);
			}
		}
		// ---- the button
		let quack = false;
		const bugsIn = (radius) => (st.drifters || []).filter((d) => d.kind === "bug" && !(d.stun > 0) && dist(st, d) <= radius + d.r).length;
		if (m.quack === "mash") quack = Math.floor(now / 70) % 2 === 0;
		else if (m.quack === "tap") {
			if (now < quackUntil) quack = true;
			else if (now > restUntil && !st.charging && bugsIn(18) > 0) { quack = true; quackUntil = now + 90; restUntil = now + 2500; }
		} else if (m.quack === "charge") {
			if (st.charging) {
				const radius = D.quackMin + (D.quackMax - D.quackMin) * st.charge;
				const danger = (st.drifters || []).some((d) => known.has(d.kind) && d.kind !== "notification" && !(d.warn > 0) && dist(st, d) < st.radius + d.r + 14);
				quack = !(bugsIn(radius) >= 3 || st.charge >= 0.95 || danger);
				if (!quack) restUntil = now + 2200;
			} else if (now > restUntil && !(st.bump > 0)) {
				if (bugsIn(D.quackMax * 0.9) >= 2) quack = true;
			}
		}
		quackHeld = quack;
		// ---- the feet
		if (now >= thinkAt) {
			thinkAt = now + m.think * (0.7 + 0.6 * rng());
			if (m.random) mind = [Math.floor(rng() * 3) - 1, Math.floor(rng() * 3) - 1];
			else mind = decide(seen, st, m, known);
		}
		await hands.hold(mind[0], mind[1], quackHeld);
		await sleep(22);
	}
	await hands.letGo();
	for (const f of await s.frames()) take(f);
	if (opts.onEvent) for (; told < referee.events.length; told++) await opts.onEvent(referee.events[told], st);
	await s.record(false);
	referee.wallSeconds = (Date.now() - t0) / 1000;
	return referee;
}

// Where to walk: towards food, away from what is known to hurt.
function decide(seen, now, m, known) {
	const duck = { x: now.x, y: now.y };
	const lead = m.lead * (m.react / 1000);
	let pull = [0, 0], best = Infinity;
	for (const d of seen.drifters || []) {
		const food = d.kind === "bug" || ((m.treats || []).includes(d.kind) && !known.has(d.kind)) || m.stubborn && (m.treats || []).includes(d.kind);
		if (!food) continue;
		const at = { x: d.x + (d.stun > 0 ? 0 : d.vx) * (lead + (m.lead ? dist(duck, d) / 90 * m.lead : 0)), y: d.y + (d.stun > 0 ? 0 : d.vy) * (lead + (m.lead ? dist(duck, d) / 90 * m.lead : 0)) };
		if (at.x < 4 || at.x > 316 || at.y < 16 || at.y > 176) continue;
		const far = dist(duck, at) * (d.stun > 0 ? 0.5 : 1);
		if (m.reach && far > m.reach) continue;
		if (far < best) { best = far; pull = [at.x - duck.x, at.y - duck.y]; }
	}
	const len = Math.hypot(pull[0], pull[1]);
	if (len > 0) pull = [pull[0] / len, pull[1] / len];
	let push = [0, 0];
	for (const d of seen.drifters || []) {
		if (!known.has(d.kind) || d.warn > 0 || hash(d.id) > m.notice) continue;
		const away = [duck.x - d.x, duck.y - d.y], far = Math.hypot(away[0], away[1]), reach = m.fear + d.r + now.radius;
		if (far < reach && far > 0) { const k = (reach - far) / m.fear * 3 / far; push = [push[0] + away[0] * k, push[1] + away[1] * k]; }
	}
	const v = [pull[0] + push[0], pull[1] + push[1]];
	return Math.hypot(v[0], v[1]) > 0.05 ? step8(v[0], v[1]) : [0, 0];
}

module.exports = { D, Referee, MANNERS, play, keyboardHands, touchHands, padHands, PAD_INIT, sleep, dist };
