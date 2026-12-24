// CarFlowAuto: cắm CarPlay mà CarFlow chưa lên thì tự mở
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

static NSString *const kLog = @"/var/mobile/Library/Caches/carflowauto.txt";
static __weak id gController;

static void DDLog(NSString *text) {
    NSString *old = [NSString stringWithContentsOfFile:kLog encoding:NSUTF8StringEncoding error:nil] ?: @"";
    if (old.length > 8000) old = [old substringFromIndex:old.length - 4000];
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.dateFormat = @"dd/MM HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"%@%@  %@\n", old, [formatter stringFromDate:[NSDate date]], text];
    [line writeToFile:kLog atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

static id DDSend(id target, NSString *name) {
    SEL sel = NSSelectorFromString(name);
    if (![target respondsToSelector:sel]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(target, sel);
}

static BOOL DDFlag(id target, NSString *name) {
    SEL sel = NSSelectorFromString(name);
    if (![target respondsToSelector:sel]) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(target, sel);
}

static BOOL DDConnected(void) {
    id device = DDSend(NSClassFromString(@"AVExternalDevice"), @"currentCarPlayExternalDevice");
    return [DDSend(device, @"screenIDs") count] > 0;
}

// Gọi mỗi giây
static void DDTick(void) {
    static NSInteger seconds = -1; // số giây từ lúc cắm CarPlay, -1 = chưa cắm
    if (!DDConnected()) {
        seconds = -1;
        return;
    }
    seconds++;
    if (seconds == 0) DDLog(@"CarPlay da ket noi");

    // Chỉ can thiệp trong lúc mới cắm
    if (seconds != 4 && seconds != 8 && seconds != 14) return;

    id controller = gController;
    if (!controller) {
        DDLog(@"chua thay CarFlow");
        return;
    }
    UIWindow *dock = DDSend(controller, @"dock");
    BOOL dockShown = dock && !dock.hidden && dock.alpha > 0.01;
    BOOL picker = DDFlag(controller, @"isPickerVisible");
    DDLog([NSString stringWithFormat:@"giay %ld: dock=%d menu=%d", (long)seconds, dockShown, picker]);

    if (!dockShown && !picker) {
        SEL show = NSSelectorFromString(@"showHomePicker");
        if ([controller respondsToSelector:show]) {
            ((void (*)(id, SEL))objc_msgSend)(controller, show);
            DDLog(@"-> tu mo CarFlow");
        }
    }
}

%hook CPRCarUIController

- (id)init {
    id result = %orig;
    gController = result;
    return result;
}

- (void)updateDockStatus {
    gController = self;
    %orig;
}

%end

%ctor {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (objc_getClass("CPRCarUIController")) {
            %init;
        }
        [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
            DDTick();
        }];
    });
}
