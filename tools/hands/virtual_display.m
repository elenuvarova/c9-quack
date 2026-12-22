// A second monitor made of software, for tools/hands/check.py on a throwaway Mac.
// Prints its display id and stays plugged in until the process ends.
// CGVirtualDisplay is a private macOS class: a test tool only, never part of the game.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
@protocol Descriptor
- (void)setQueue:(dispatch_queue_t)q;
- (void)setName:(NSString *)n;
- (void)setMaxPixelsWide:(unsigned)w;
- (void)setMaxPixelsHigh:(unsigned)h;
- (void)setSizeInMillimeters:(CGSize)s;
- (void)setVendorID:(unsigned)v;
- (void)setProductID:(unsigned)p;
- (void)setSerialNum:(unsigned)s;
@end
@protocol Mode
- (id)initWithWidth:(unsigned)w height:(unsigned)h refreshRate:(double)r;
@end
@protocol Settings
- (void)setModes:(NSArray *)m;
- (void)setHiDPI:(unsigned)h;
@end
@protocol Display
- (id)initWithDescriptor:(id)d;
- (BOOL)applySettings:(id)s;
- (unsigned)displayID;
@end
int main(int argc, char **argv) {
	// A CI Mac has no monitor and drops its stand-in once a real or virtual one appears, so the
	// check plugs in two: `laptop` first, then `tv`.
	BOOL tv = argc > 1 && strcmp(argv[1], "tv") == 0;
	unsigned w = tv ? 1920 : 1440, h = tv ? 1080 : 900;
	@autoreleasepool {
		id<Descriptor> d = [NSClassFromString(@"CGVirtualDisplayDescriptor") new];
		[d setQueue:dispatch_get_main_queue()];
		[d setName:tv ? @"Booth TV" : @"Laptop"];
		[d setMaxPixelsWide:w];
		[d setMaxPixelsHigh:h];
		[d setSizeInMillimeters:CGSizeMake(930, 523)];
		[d setVendorID:0x1234];
		[d setProductID:tv ? 0x5678 : 0x5679];
		[d setSerialNum:tv ? 2 : 1];
		id display = [(id<Display>)[NSClassFromString(@"CGVirtualDisplay") alloc] initWithDescriptor:d];
		id mode = [(id<Mode>)[NSClassFromString(@"CGVirtualDisplayMode") alloc] initWithWidth:w height:h refreshRate:60];
		id<Settings> s = [NSClassFromString(@"CGVirtualDisplaySettings") new];
		[s setHiDPI:0];
		[s setModes:@[ mode ]];
		BOOL ok = display != nil && [(id<Display>)display applySettings:s];
		if (!ok) return 1;
		// A new monitor may start as a mirror: extend instead, to the right of the first one.
		sleep(2);
		CGDirectDisplayID mine = [(id<Display>)display displayID], all[8];
		uint32_t n = 0;
		CGGetOnlineDisplayList(8, all, &n);
		CGDisplayConfigRef c;
		CGBeginDisplayConfiguration(&c);
		for (uint32_t i = 0; i < n; i++) CGConfigureDisplayMirrorOfDisplay(c, all[i], kCGNullDirectDisplay);
		CGError e = CGCompleteDisplayConfiguration(c, kCGConfigureForSession);
		sleep(1);
		CGBeginDisplayConfiguration(&c);
		for (uint32_t i = 0; i < n; i++)
			if (all[i] != mine) {
				CGConfigureDisplayOrigin(c, all[i], 0, 0);
				CGConfigureDisplayOrigin(c, mine, (int32_t)CGDisplayPixelsWide(all[i]), 0);
			}
		CGError f = CGCompleteDisplayConfiguration(c, kCGConfigureForSession);
		printf("display %u ok, %u online, unmirror %d, place %d", mine, n, e, f);
		for (uint32_t i = 0; i < n; i++) {
			CGRect r = CGDisplayBounds(all[i]);
			printf(", %u at %.0f,%.0f %.0fx%.0f mirrors %u", all[i], r.origin.x, r.origin.y, r.size.width, r.size.height, CGDisplayMirrorsDisplay(all[i]));
		}
		printf("\n");
		fflush(stdout);
		dispatch_main();
	}
}
