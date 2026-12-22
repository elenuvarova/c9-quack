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
int main(void) {
	@autoreleasepool {
		id<Descriptor> d = [NSClassFromString(@"CGVirtualDisplayDescriptor") new];
		[d setQueue:dispatch_get_main_queue()];
		[d setName:@"Booth TV"];
		[d setMaxPixelsWide:1920];
		[d setMaxPixelsHigh:1080];
		[d setSizeInMillimeters:CGSizeMake(930, 523)];
		[d setVendorID:0x1234];
		[d setProductID:0x5678];
		[d setSerialNum:1];
		id display = [(id<Display>)[NSClassFromString(@"CGVirtualDisplay") alloc] initWithDescriptor:d];
		id mode = [(id<Mode>)[NSClassFromString(@"CGVirtualDisplayMode") alloc] initWithWidth:1920 height:1080 refreshRate:60];
		id<Settings> s = [NSClassFromString(@"CGVirtualDisplaySettings") new];
		[s setHiDPI:0];
		[s setModes:@[ mode ]];
		BOOL ok = display != nil && [(id<Display>)display applySettings:s];
		printf("display %u ok %d\n", display ? [(id<Display>)display displayID] : 0, ok);
		fflush(stdout);
		if (!ok) return 1;
		dispatch_main();
	}
}
