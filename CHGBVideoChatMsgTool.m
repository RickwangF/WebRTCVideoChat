//
//  CHGBVideoChatMsgTool.m

#import "CHGBVideoChatMsgTool.h"

static NSString * const kVideoChatUnreadMsg = @"VideoChatUnreadMsg.json"; // 保存音视频通话消息的json文件名
static NSMutableArray *_unreadMsgArr;
static NSMutableArray *_needRemoveArr;
static BOOL _nextTimeWontAdd;
static dispatch_semaphore_t semaphore;

@interface CHGBVideoChatMsgTool ()

/// 未读的音视频通话消息数组
@property (nonatomic, strong, class) NSMutableArray *unreadMsgArr;

/// 需要移除的未读消息数组
@property (nonatomic, strong, class) NSMutableArray *needRemoveArr;

/// 下次不添加未读消息的标志
@property (nonatomic, assign, class) BOOL nextTimeWontAdd;

@end

@implementation CHGBVideoChatMsgTool

+ (void)load {
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(appBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(appDidEnterBackground:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(appWillTerminate:) name:UIApplicationWillTerminateNotification object:nil];
    semaphore = dispatch_semaphore_create(1);
}

@dynamic unreadMsgArr, needRemoveArr, nextTimeWontAdd;

#pragma mark - Property

+ (NSMutableArray *)unreadMsgArr {
    if (!_unreadMsgArr) {
        _unreadMsgArr = [NSMutableArray array];
    }
    return _unreadMsgArr;
}

+ (void)setUnreadMsgArr:(NSMutableArray *)unreadMsgArr {
    _unreadMsgArr = unreadMsgArr;
}

+ (NSMutableArray *)needRemoveArr {
    if (!_needRemoveArr) {
        _needRemoveArr = [NSMutableArray array];
    }
    return _needRemoveArr;
}

+ (void)setNeedRemoveArr:(NSMutableArray *)needRemoveArr {
    _needRemoveArr = needRemoveArr;
}

+ (BOOL)nextTimeWontAdd {
    return _nextTimeWontAdd;
}

/// 设置下次音频通话消息不保存
/// @param nextTimeWontAdd 下次不保存的标志
+ (void)setNextTimeWontAdd:(BOOL)nextTimeWontAdd {
    _nextTimeWontAdd = nextTimeWontAdd;
}

#pragma mark - Method

/// 保存未读的音视频通话消息
/// @param msgId 消息的本地ID
+ (void)saveUnreadVideoChatMsg:(NSString *)msgId {
    // 写入操作加锁
    dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)));
    if ([msgId hasContent] && ![self.unreadMsgArr containsObject:msgId]) {
        if (_nextTimeWontAdd) {
            _nextTimeWontAdd = NO;
            return;
        }
        
        [self.unreadMsgArr addObject:msgId];
    }
    dispatch_semaphore_signal(semaphore);
}

/// 查看消息ID是否在未读音视频通话消息中
/// @param msgId 消息的本地ID
+ (BOOL)containsUnreadVideoChatMsg:(NSString *)msgId {
    return [self.unreadMsgArr containsObject:msgId];
}

/// 将消息的ID加入到需要移除的未读音视频通话消息数组中
/// @param msgId 消息的本地ID
+ (void)addVideoChatMsgToNeedRemoveArray:(NSString *)msgId {
    // 写入需要移除的数组加锁
    dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)));
    if ([msgId hasContent] && ![self.needRemoveArr containsObject:msgId]) {
        [self.needRemoveArr addObject:msgId];
    }
    dispatch_semaphore_signal(semaphore);
}

/// 清除需要移除的未读音视频通话消息数组
+ (void)clearNeedRemoveArray {
    if (self.needRemoveArr != nil && self.needRemoveArr.count > 0) {
        [self.needRemoveArr enumerateObjectsUsingBlock:^(id  _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
            NSString *msgId = (NSString *)obj;
            [self.unreadMsgArr removeObject:msgId];
        }];
        [self.needRemoveArr removeAllObjects];
    }
    [self writeUnreadMsgArray];
}

/// 移除未读的音视频通话消息
/// @param msgId 消息的本地ID
+ (void)removeUnreadVideoChatMsg:(NSString *)msgId {
    if ([msgId hasContent]) {
        [self.unreadMsgArr removeObject:msgId];
    }
}

#pragma mark - Private Method

+ (NSString *)documentPathWithFileName:(NSString *)fileName {
    NSString *document = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *documentPath = [document stringByAppendingPathComponent:fileName];
    return documentPath;
}

+ (void)writeToFile:(NSString *)documentPath data:(id)data {
    // 写入文件操作加锁
    dispatch_semaphore_wait(semaphore, dispatch_time(DISPATCH_TIME_NOW, (ino64_t)(1 * NSEC_PER_SEC)));
    if (data) {
        NSData *jsonData = [NSJSONSerialization dataWithJSONObject:data options:NSJSONWritingPrettyPrinted error:nil];
        NSString *jsonStr = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
        [jsonStr writeToFile:documentPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
    dispatch_semaphore_signal(semaphore);
}

+ (void)readUnreadMsgArray {
    NSString *documentPath = [self documentPathWithFileName:kVideoChatUnreadMsg];
    NSData *data = [[NSData alloc] initWithContentsOfFile:documentPath];
    if (!data) {
        return;
    }
    
    NSArray *dataArray = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableLeaves error:nil];
    if (!dataArray) {
        return;
    }
    
    if (dataArray.count == 0) {
        return;
    }
    
    // 利用NSSet去重
    NSSet *unreadMsgSet = [[NSSet alloc] initWithArray:dataArray];
    if (unreadMsgSet.count > 0) {
        [self.unreadMsgArr addObjectsFromArray:unreadMsgSet.allObjects];
    }
    // 读出文件中的数据后，清空文件内容
    NSString *filePath = [self documentPathWithFileName:kVideoChatUnreadMsg];
    [self writeToFile:filePath data:@[]];
}

+ (void)writeUnreadMsgArray {
    if (self.unreadMsgArr == nil) {
        return;
    }
    
    // 存储文件的时候进行去重
    NSMutableArray *unreadMsgs = [NSMutableArray array];
    NSSet *unreadMsgSet = [[NSSet alloc] initWithArray:self.unreadMsgArr];
    if (unreadMsgSet.count > 0) {
        [unreadMsgs addObjectsFromArray:unreadMsgSet.allObjects];
    }
    NSString *filePath = [self documentPathWithFileName:kVideoChatUnreadMsg];
    [self writeToFile:filePath data:unreadMsgs];
}

#pragma mark - Action

+ (void)appBecomeActive:(NSNotification *)sender {
    [self readUnreadMsgArray];
}

+ (void)appDidEnterBackground:(NSNotification *)sender {
    [self writeUnreadMsgArray];
}

+ (void)appWillTerminate:(NSNotification *)sender {
    [self writeUnreadMsgArray];
}

@end
