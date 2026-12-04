#import <Preferences/PSListController.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
@interface SBSRelaunchAction : NSObject
+ (instancetype)actionWithReason:(NSString *)reason options:(NSUInteger)options targetURL:(NSURL *)url;
@end
@interface FBSSystemService : NSObject
+ (instancetype)sharedService;
- (void)sendActions:(NSSet *)actions withResult:(id)result;
@end
@interface CPTRootController : PSListController
- (void)respring;
@end
@implementation CPTRootController
- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
- (void)respring {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Respring?" message:@"Disconnect CarPlay before restarting the iPhone interface." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    __weak CPTRootController *weakSelf = self;
    [a addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action) {
        dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_LAZY | RTLD_LOCAL);
        dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices", RTLD_LAZY | RTLD_LOCAL);
        Class ac=NSClassFromString(@"SBSRelaunchAction"), sc=NSClassFromString(@"FBSSystemService");
        @try {
            if ([ac respondsToSelector:@selector(actionWithReason:options:targetURL:)] && [sc respondsToSelector:@selector(sharedService)]) {
                SBSRelaunchAction *r=[ac actionWithReason:@"RestartRenderServer" options:5 targetURL:nil];
                FBSSystemService *s=[sc sharedService];
                if (r && [s respondsToSelector:@selector(sendActions:withResult:)]) { [s sendActions:[NSSet setWithObject:r] withResult:nil]; return; }
            }
        } @catch (__unused NSException *e) {}
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC/2), dispatch_get_main_queue(), ^{
            UIAlertController *error=[UIAlertController alertControllerWithTitle:@"Respring unavailable" message:@"Use your usual jailbreak utility." preferredStyle:UIAlertControllerStyleAlert];
            [error addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:error animated:YES completion:nil];
        });
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
@interface CPTDiagnosticsController : PSListController @end
@implementation CPTDiagnosticsController
- (NSArray *)specifiers { if (!_specifiers) _specifiers=[self loadSpecifiersFromPlistName:@"Diagnostics" target:self]; return _specifiers; }
@end
@interface CPTChangelogController : PSListController @end
@implementation CPTChangelogController
- (NSArray *)specifiers { if (!_specifiers) _specifiers=[self loadSpecifiersFromPlistName:@"Changelog" target:self]; return _specifiers; }
@end
