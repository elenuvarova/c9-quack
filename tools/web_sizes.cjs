#!/usr/bin/env node
// Screenshots of the booth screens of build/web at many window sizes, headless, and a flash check
// on the running game. Usage: node tools/web_sizes.cjs <out-dir>
// (playwright-core on NODE_PATH, as for tools/web_play.cjs). Prints one line per size: whether the
// field fits, how many screen pixels one game pixel gets, and how tall the smallest text is.
// Then films FLASH_SECONDS (default 20) of the demo run as frames for tools/check_flashes.py.
const http = require("http"), fs = require("fs"), path = require("path");
const { chromium } = require("playwright-core");
const ROOT = path.resolve(__dirname, "..", "build", "web");
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".png": "image/png" };
const SIZES = [[1920, 1080, 1], [3840, 2160, 1], [2560, 1440, 1], [1366, 768, 1], [1280, 800, 1], [1024, 768, 1], [1512, 945, 2],
	[2560, 1080, 1], [844, 390, 3], [667, 375, 2], [932, 430, 3], [390, 844, 3], [1180, 820, 2]];
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
	const out = process.argv[2];
	fs.mkdirSync(path.join(out, "flash"), { recursive: true });
	const html = fs.readFileSync(path.join(ROOT, "index.html"), "utf8").replace(/"args":\s*\[[^\]]*\]/, '"args":["--","--qa"]');
	const server = http.createServer((q, r) => {
		const f = q.url.split("?")[0];
		if (f === "/") { r.writeHead(200, { "Content-Type": "text/html" }); return r.end(html); }
		const full = path.join(ROOT, f);
		if (!full.startsWith(ROOT) || !fs.existsSync(full)) { r.writeHead(404); return r.end(); }
		r.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream" });
		fs.createReadStream(full).pipe(r);
	});
	await new Promise((r) => server.listen(0, "127.0.0.1", r));
	const url = `http://127.0.0.1:${server.address().port}/`;
	const browser = await chromium.launch({ args: ["--use-angle=metal"] });
	let bad = 0;
	const open = async (w, h, dpr) => {
		const ctx = await browser.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
		const page = await ctx.newPage();
		await page.goto(url);
		await page.waitForSelector("#boot", { state: "detached", timeout: 90000 });
		await page.waitForFunction(() => window.__quack, null, { timeout: 10000 });
		return [ctx, page];
	};
	const one = async ([w, h, dpr]) => {
		const [ctx, page] = await open(w, h, dpr);
		await sleep(600);
		const f = await page.evaluate(() => { const c = document.getElementById("canvas"), r = c.getBoundingClientRect(); return { x: r.x, y: r.y, r: r.right, b: r.bottom, k: c.width / 320 }; });
		const ok = f.x >= 0 && f.y >= 0 && f.r <= w && f.b <= h && Number.isInteger(f.k);
		if (!ok) bad += 1;
		await page.screenshot({ path: path.join(out, `${w}x${h}@${dpr}-title.png`) });
		await page.keyboard.down("Space"); await sleep(100); await page.keyboard.up("Space");
		await page.waitForFunction(() => window.__quack.screen === "play", null, { timeout: 5000 });
		await sleep(2500);
		await page.screenshot({ path: path.join(out, `${w}x${h}@${dpr}-play.png`) });
		console.log(`${ok ? "PASS" : "FAIL"} ${w}x${h}@${dpr}: x${f.k}, field ${Math.round((f.r - f.x) / w * 100)}% of the width`);
		await ctx.close();
	};
	if (!process.env.FLASH_ONLY) for (let i = 0; i < SIZES.length; i += 4) await Promise.all(SIZES.slice(i, i + 4).map(one));
	// Frames straight from the canvas at a fixed 60 per second of real time, small: only brightness matters.
	const [ctx, page] = await open(640, 360, 1);
	await page.keyboard.down("Space"); await sleep(100); await page.keyboard.up("Space");
	const frames = await page.evaluate(async (seconds) => {
		const c = document.getElementById("canvas"), k = document.createElement("canvas"); k.width = 32; k.height = 18;
		const g = k.getContext("2d", { willReadFrequently: true }), list = [];
		g.imageSmoothingQuality = "high"; // average the pixels, do not sample them
		const send = (type, code, key, kc) => c.dispatchEvent(new KeyboardEvent(type, { code, key, keyCode: kc, which: kc, bubbles: true }));
		const t0 = performance.now();
		await new Promise((done) => requestAnimationFrame(function tick(t) {
			const s = (t - t0) / 1000;
			// Hammer quacks the whole time: the brightest thing the game does.
			send(s % 0.3 < 0.04 ? "keydown" : "keyup", "Space", " ", 32); // as fast as quack_cooldown lets
			g.drawImage(c, 0, 0, 32, 18);
			list.push([s, Array.from(g.getImageData(0, 0, 32, 18).data)]);
			if (s < seconds) requestAnimationFrame(tick); else done();
		}));
		return list;
	}, Number(process.env.FLASH_SECONDS || 20));
	fs.writeFileSync(path.join(out, "flash", "frames.json"), JSON.stringify(frames));
	console.log(`filmed ${frames.length} frames`);
	await browser.close(); server.close();
	process.exit(bad ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
