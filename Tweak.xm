#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreFoundation/CoreFoundation.h>
#import <math.h>

static NSString *const Domain=@"com.tillman109.carplaytweaks";
static BOOL enabled, batteryEnabled, clockEnabled, batteryBold, clockBold, colours, diagnostics;
static CGFloat batteryScale, clockScale;
static NSMapTable<UIView *, UIView *> *overlays;
static NSMapTable<UIView *, NSNumber *> *originalOpacity;
static NSUInteger ticks;
static id Pref(NSString *key) {
    return CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key,(__bridge CFStringRef)Domain));
}
static BOOL Flag(NSString *key, BOOL fallback) {
    id x=Pref(key); return [x respondsToSelector:@selector(boolValue)] ? [x boolValue] : fallback;
}
static CGFloat Scale(NSString *key) {
    id x=Pref(key); CGFloat v=[x respondsToSelector:@selector(doubleValue)] ? [x doubleValue] : 1.25;
    return isfinite(v) ? MAX(1,MIN(1.4,v)) : 1.25;
}
static void ReadPrefs(void) {
    CFPreferencesAppSynchronize((__bridge CFStringRef)Domain);
    enabled=Flag(@"Enabled",NO); batteryEnabled=Flag(@"BatteryEnabled",YES);
    clockEnabled=Flag(@"ClockEnabled",YES); batteryBold=Flag(@"BatteryBold",YES);
    clockBold=Flag(@"ClockBold",YES); colours=Flag(@"BatteryColours",YES);
    diagnostics=Flag(@"Diagnostics",NO); batteryScale=Scale(@"BatteryScale"); clockScale=Scale(@"ClockScale");
}
static NSString *Name(UIView *v) { return NSStringFromClass(v.class); }
static BOOL Contains(NSString *s, NSString *needle) {
    return [s rangeOfString:needle options:NSCaseInsensitiveSearch].location!=NSNotFound;
}
static BOOL Good(CGRect r) {
    return !CGRectIsEmpty(r) && isfinite(r.origin.x) && isfinite(r.origin.y) && isfinite(r.size.width) && isfinite(r.size.height);
}
static BOOL Visible(UIView *v, UIView *root) {
    for (UIView *p=v;p;p=p.superview) {
        if (p.hidden || p.alpha<.05) return NO;
        if (p==root) return YES;
    }
    return NO;
}
@interface CPTIndicator : UIView
@property(nonatomic) BOOL battery, dark, bold, adaptive, charging, lowPower;
@property(nonatomic) CGFloat charge;
@property(nonatomic,copy) NSString *clockText;
@property(nonatomic) CGFloat clockFontSize;
@end
@implementation CPTIndicator
- (void)drawRect:(CGRect)rect {
    (void)rect;
    CGRect b=self.bounds;
    if (!self.battery) {
        UIColor *ink=self.dark?UIColor.whiteColor:UIColor.blackColor;
        UIFont *font=[UIFont monospacedDigitSystemFontOfSize:self.clockFontSize weight:self.bold?UIFontWeightBold:UIFontWeightRegular];
        NSDictionary *attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:ink};
        CGSize sz=[self.clockText sizeWithAttributes:attrs];
        if (sz.width>b.size.width && sz.width>0) {
            font=[font fontWithSize:font.pointSize*b.size.width/sz.width*.98];
            attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:ink};
            sz=[self.clockText sizeWithAttributes:attrs];
        }
        [self.clockText drawAtPoint:CGPointMake((b.size.width-sz.width)/2,(b.size.height-sz.height)/2) withAttributes:attrs];
        return;
    }
    CGFloat w=b.size.width,h=b.size.height;
    UIColor *body=self.dark?UIColor.whiteColor:UIColor.blackColor;
    UIColor *ink=self.dark?UIColor.blackColor:UIColor.whiteColor;
    if (self.adaptive) {
        if (self.charging) {body=[UIColor colorWithRed:.10 green:.62 blue:.25 alpha:1];ink=UIColor.blackColor;}
        else if (self.lowPower) {body=UIColor.systemYellowColor;ink=UIColor.blackColor;}
        else if (self.charge<.20) {body=[UIColor colorWithRed:.73 green:.10 blue:.13 alpha:1];ink=UIColor.whiteColor;}
    }
    CGRect shell=CGRectMake(0.6,0.6,w-h*.20-1,h-1.2);
    UIBezierPath *outline=[UIBezierPath bezierPathWithRoundedRect:shell cornerRadius:h*.23];
    [body setStroke]; outline.lineWidth=1.2; [outline stroke];
    CGRect inner=CGRectInset(shell,1.7,1.7);
    UIBezierPath *base=[UIBezierPath bezierPathWithRoundedRect:inner cornerRadius:h*.13];
    [body setFill]; [base fill];
    CGContextRef ctx=UIGraphicsGetCurrentContext();
    CGContextSaveGState(ctx);
    [base addClip];
    [[ink colorWithAlphaComponent:.20] setFill];
    CGFloat cut=inner.size.width*MAX(0,MIN(1,self.charge));
    UIRectFill(CGRectMake(inner.origin.x+cut,inner.origin.y,inner.size.width-cut,inner.size.height));
    CGContextRestoreGState(ctx);
    CGRect nub=CGRectMake(CGRectGetMaxX(shell)+1,h*.32,h*.12,h*.36);
    [body setFill]; [[UIBezierPath bezierPathWithRoundedRect:nub cornerRadius:h*.06] fill];
    NSString *value=[NSString stringWithFormat:@"%ld",(long)lround(self.charge*100)];
    UIFont *font=[UIFont monospacedDigitSystemFontOfSize:h*.73 weight:self.bold?UIFontWeightBold:UIFontWeightMedium];
    NSDictionary *attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:ink};
    CGSize sz=[value sizeWithAttributes:attrs];
    if (sz.width>inner.size.width) {
        font=[font fontWithSize:font.pointSize*inner.size.width/sz.width*.95];
        attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:ink};
        sz=[value sizeWithAttributes:attrs];
    }
    [value drawAtPoint:CGPointMake(CGRectGetMidX(shell)-sz.width/2,(h-sz.height)/2) withAttributes:attrs];
}
@end

static void Restore(UIView *v) {
    UIView *o=[overlays objectForKey:v];
    if (o) [o removeFromSuperview];
    NSNumber *a=[originalOpacity objectForKey:v];
    if (a && v.layer.opacity==0) v.layer.opacity=a.floatValue;
    [overlays removeObjectForKey:v]; [originalOpacity removeObjectForKey:v];
}
static BOOL LocalWindow(UIWindow *w) {
    return [Name(w) isEqualToString:@"DBStatusBarWindow"] &&
    [NSStringFromClass(w.rootViewController.class) isEqualToString:@"DBRootStatusBarViewController"] &&
    [w.windowScene.session.role isEqualToString:@"UIWindowSceneSessionRoleCarPlay"] &&
    w.bounds.size.width>=250 && w.bounds.size.height>=28 && w.bounds.size.height<=85;
}
static void Collect(UIView *v, NSMutableArray<UIView *> *all, NSUInteger depth) {
    if (!v || depth>18 || all.count>=1000 || [v isKindOfClass:CPTIndicator.class]) return;
    [all addObject:v];
    for (UIView *c in v.subviews) Collect(c,all,depth+1);
}
static BOOL BatteryClass(UIView *v) {
    NSString *n=Name(v);
    return Contains(n,@"Battery") && (Contains(n,@"View")||Contains(n,@"Glyph")) &&
        !Contains(n,@"Container") && !Contains(n,@"Charging") &&
        !Contains(n,@"Fill") && !Contains(n,@"Bolt") && !Contains(n,@"Label");
}
static BOOL ClockText(UILabel *v) {
    NSString *s=v.text;
    if (!s.length || s.length>12) return NO;
    return [s rangeOfString:@"^[0-9]{1,2}[:.][0-9]{2}(\\s?[AP]M)?$" options:NSRegularExpressionSearch|NSCaseInsensitiveSearch].location!=NSNotFound;
}
static BOOL ClockClass(UILabel *v, UIView *root) {
    if (!ClockText(v)) return NO;
    for (UIView *p=v;p && p!=root;p=p.superview) {
        NSString *n=Name(p);
        if (Contains(n,@"Clock")||Contains(n,@"TimeItem")||Contains(n,@"TimeView")||Contains(n,@"TimeLabel")) return YES;
    }
    // The exact time string is accepted only within the already validated local dock window.
    return YES;
}
static BOOL IsAncestor(UIView *a,UIView *v) {
    for (UIView *p=v;p;p=p.superview) if(p==a) return YES;
    return NO;
}
static BOOL Obstacle(UIView *v) {
    NSString *n=Name(v);
    return Contains(n,@"Signal")||Contains(n,@"Wifi")||Contains(n,@"Cellular")||
      Contains(n,@"DataNetwork")||Contains(n,@"AppDockButton")||Contains(n,@"HomeButton")||
      Contains(n,@"LauncherButton")||[v isKindOfClass:UILabel.class]||[v isKindOfClass:UIImageView.class];
}
static CGRect Fit(UIView *v, UIView *root, NSArray<UIView *> *all, CGFloat scale) {
    CGRect base=[v convertRect:v.bounds toView:root];
    if (!Good(base) || base.size.width<8 || base.size.width>100 || base.size.height<6 || base.size.height>40) return CGRectNull;
    CGRect safe=CGRectInset(root.bounds,4,2);
    for (CGFloat s=scale;s>=.999;s-=.025) {
        CGFloat factor=MAX(1,s);
        CGRect r=CGRectInset(base,-base.size.width*(factor-1)/2,-base.size.height*(factor-1)/2);
        if (!CGRectContainsRect(safe,r)) continue;
        BOOL collision=NO;
        for (UIView *other in all) {
            if (other==v || IsAncestor(v,other)||IsAncestor(other,v) || !Obstacle(other)||!Visible(other,root)) continue;
            CGRect q=[other convertRect:other.bounds toView:root];
            if (Good(q) && q.size.width<root.bounds.size.width*.5 && CGRectIntersectsRect(r,CGRectInset(q,-1,-1))) {
                collision=YES; break;
            }
        }
        if (!collision) return r;
    }
    return CGRectNull;
}
static void Apply(UIView *v,UIView *root,CGRect frame,BOOL battery,CGFloat level,BOOL charging,NSMutableSet<UIView *> *keep) {
    CPTIndicator *o=(CPTIndicator *)[overlays objectForKey:v];
    if (!o) {
        o=[[CPTIndicator alloc] initWithFrame:frame];
        o.backgroundColor=UIColor.clearColor; o.opaque=NO;
        o.userInteractionEnabled=NO; o.accessibilityElementsHidden=YES;
        o.contentMode=UIViewContentModeRedraw;
        [overlays setObject:o forKey:v];
        [originalOpacity setObject:@(v.layer.opacity) forKey:v];
    } else if (v.layer.opacity!=0) {
        [originalOpacity setObject:@(v.layer.opacity) forKey:v];
    }
    if (o.superview!=root) { [o removeFromSuperview]; [root addSubview:o]; }
    o.frame=frame;
    o.battery=battery;
    o.dark=root.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
    o.bold=battery?batteryBold:clockBold; o.adaptive=colours;
    o.charge=level;o.charging=charging;o.lowPower=NSProcessInfo.processInfo.lowPowerModeEnabled;
    if (!battery) {
        UILabel *l=(UILabel *)v;
        o.clockText=l.text; o.clockFontSize=l.font.pointSize*frame.size.height/MAX(1,[v convertRect:v.bounds toView:root].size.height);
    }
    [o setNeedsDisplay];
    [root bringSubviewToFront:o];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    v.layer.opacity=0;
    [CATransaction commit];
    [keep addObject:v];
}
static void Tick(void) {
    if ((ticks++%5)==0) ReadPrefs();
    if (!enabled && !diagnostics && overlays.count==0) return;
    NSMutableSet<UIView *> *keep=[NSMutableSet set];
    NSMutableString *report=diagnostics?[NSMutableString stringWithFormat:@"CarPlay Tweaks 1.0.0\nDate=%@\nEnabled=%d\n",NSDate.date,enabled]:nil;
    UIDevice *device=UIDevice.currentDevice;
    if (enabled && batteryEnabled && !device.batteryMonitoringEnabled) device.batteryMonitoringEnabled=YES;
    CGFloat level=device.batteryLevel;
    BOOL charging=device.batteryState==UIDeviceBatteryStateCharging||device.batteryState==UIDeviceBatteryStateFull;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (!Contains(Name(w),@"StatusBar")) continue;
            UIView *root=w.rootViewController.viewIfLoaded;
            if (!root || !Good(root.bounds)) continue;
            BOOL local=LocalWindow(w);
            NSMutableArray<UIView *> *all=[NSMutableArray array];Collect(root,all,0);
            if (report) {
                [report appendFormat:@"\nWindow %@ role=%@ local=%d bounds=%@\n",Name(w),scene.session.role,local,NSStringFromCGRect(w.bounds)];
                for (UIView *v in all) [report appendFormat:@"%@ frame=%@ hidden=%d alpha=%.2f parent=%@\n",Name(v),NSStringFromCGRect([v convertRect:v.bounds toView:root]),v.hidden,v.alpha,v.superview?Name(v.superview):@"none"];
            }
            if (!enabled || !local || w.hidden || root.hidden || root.traitCollection.userInterfaceStyle==UIUserInterfaceStyleUnspecified) continue;
            NSMutableArray<UIView *> *batteries=[NSMutableArray array],*clocks=[NSMutableArray array];
            for (UIView *v in all) {
                if (!Visible(v,root)) continue;
                if (BatteryClass(v)) {
                    CGRect r=[v convertRect:v.bounds toView:root];
                    if (Good(r)&&r.size.width>=12&&r.size.width<=65&&r.size.height>=6&&r.size.height<=35&&r.size.width>r.size.height*1.35) [batteries addObject:v];
                }
                if ([v isKindOfClass:UILabel.class] && ClockClass((UILabel *)v,root)) [clocks addObject:v];
            }
            // Prefer an outer battery view over a nested implementation detail; ambiguity means no change.
            NSMutableArray<UIView *> *outer=[NSMutableArray array];
            for (UIView *v in batteries) {
                BOOL nested=NO;
                for (UIView *p in batteries) if (p!=v && IsAncestor(p,v)) {nested=YES;break;}
                if (!nested) [outer addObject:v];
            }
            if (report) [report appendFormat:@"Candidates battery=%lu clock=%lu levelAvailable=%d\n",(unsigned long)outer.count,(unsigned long)clocks.count,level>=0&&level<=1];
            if (batteryEnabled && outer.count==1 && level>=0 && level<=1) {
                UIView *v=outer.firstObject; CGRect f=Fit(v,root,all,batteryScale);
                if (Good(f)) Apply(v,root,f,YES,level,charging,keep);
            }
            if (clockEnabled && clocks.count==1) {
                UIView *v=clocks.firstObject; CGRect f=Fit(v,root,all,clockScale);
                if (Good(f)) Apply(v,root,f,NO,0,NO,keep);
            }
        }
    }
    for (UIView *v in overlays.keyEnumerator.allObjects) if (![keep containsObject:v]) Restore(v);
    if (report && ticks%5==1) {
        [report appendFormat:@"\nApplied=%lu\n",(unsigned long)keep.count];
        NSString *dir=NSSearchPathForDirectoriesInDomains(NSCachesDirectory,NSUserDomainMask,YES).firstObject;
        NSString *path=[dir stringByAppendingPathComponent:@"CarPlayTweaks-Status.txt"];
        if (!path || ![report writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:NULL])
            [report writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"CarPlayTweaks-Status.txt"] atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    }
}
%ctor {
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"CarPlay"]) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        overlays=[NSMapTable strongToStrongObjectsMapTable];
        originalOpacity=[NSMapTable strongToStrongObjectsMapTable];
        ReadPrefs();
        [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(__unused NSTimer *t){ @autoreleasepool { Tick(); } }];
    });
}
