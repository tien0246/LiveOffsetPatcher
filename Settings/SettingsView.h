#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

#define kSettingsViewMadeByTextDefault @"Made by tien0246"

typedef NS_ENUM(NSInteger, MenuComponentType) {
    MenuComponentTypeUnknown,
    MenuComponentTypeSlider,
    MenuComponentTypeSwitch,
    MenuComponentTypeSliderWithSwitch,
    MenuComponentTypeLabel,
    MenuComponentTypeDropdown,
    MenuComponentTypeThemeSelector,
    MenuComponentTypeTextInput,
    MenuComponentTypeDoubleTextInput,
    MenuComponentTypeInfoLabel,
    MenuComponentTypeButton
};

typedef NS_ENUM(NSInteger, ThemeIdentifier) {
    ThemeIdentifierDefault,
    ThemeIdentifierBlue,
    ThemeIdentifierPink
};

typedef void (^SwitchChangeHandler)(BOOL on);
typedef void (^ButtonActionHandler)(void);
typedef void (^TextChangeHandler)(NSString *newText);
typedef void (^DropdownChangeHandler)(NSInteger selectedIndex);

@protocol MenuComponentDelegate <NSObject>
@optional
- (void)switchValueChanged:(BOOL)on forKey:(NSString *)key;
- (void)sliderValueChanged:(CGFloat)value forKey:(NSString *)key;
- (void)dropdownValueChanged:(NSInteger)selectedIndex value:(NSString *)selectedValue forKey:(NSString *)key;
- (void)themeChanged:(ThemeIdentifier)themeIdentifier;
- (void)textInputValueChanged:(NSString *)value forKey:(NSString *)key;
@end

@interface MenuComponent : NSObject
@property (nonatomic, strong) NSString *title;
@property (nonatomic, strong, nullable) NSString *key;
@property (nonatomic, assign) MenuComponentType type;
@property (nonatomic, weak, nullable) id<MenuComponentDelegate> delegate;
@property (nonatomic, assign) CGFloat minValue;
@property (nonatomic, assign) CGFloat maxValue;
@property (nonatomic, assign) CGFloat currentValue;
@property (nonatomic, assign) BOOL switchValue;
@property (nonatomic, assign) CGFloat labelFontSize;
@property (nonatomic, assign) NSTextAlignment labelAlignment;
@property (nonatomic, assign) UIFontWeight labelFontWeight;
@property (nonatomic, strong, nullable) NSArray<NSString *> *options;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, copy, nullable) SwitchChangeHandler switchChangeHandler;
@property (nonatomic, copy, nullable) DropdownChangeHandler dropdownChangeHandler;
@property (nonatomic, strong, nullable) NSString *defaultText;
@property (nonatomic, strong, nullable) NSString *placeholder;
@property (nonatomic, strong, nullable) NSString *currentText;
@property (nonatomic, copy, nullable) TextChangeHandler textChangeHandler;
@property (nonatomic, copy, nullable) ButtonActionHandler actionHandler;

@property (nonatomic, strong, nullable) NSString *title2;
@property (nonatomic, strong, nullable) NSString *key2;
@property (nonatomic, strong, nullable) NSString *placeholder2;
@property (nonatomic, strong, nullable) NSString *currentText2;
@property (nonatomic, copy, nullable) TextChangeHandler textChangeHandler2;
@property (nonatomic, copy, nullable) ButtonActionHandler deleteActionHandler;
@property (nonatomic, strong, nullable) NSString *rightTitle;

+ (instancetype)sliderComponentWithTitle:(NSString *)title key:(nullable NSString *)key min:(CGFloat)min max:(CGFloat)max initial:(CGFloat)initial;
+ (instancetype)switchComponentWithTitle:(NSString *)title key:(nullable NSString *)key initial:(BOOL)initial changeHandler:(nullable SwitchChangeHandler)handler deleteActionHandler:(nullable ButtonActionHandler)deleteHandler;
+ (instancetype)sliderWithSwitchComponentWithTitle:(NSString *)title key:(nullable NSString *)key min:(CGFloat)min max:(CGFloat)max initial:(CGFloat)initial switchInitial:(BOOL)switchInitial;
+ (instancetype)labelComponentWithText:(NSString *)text;
+ (instancetype)labelComponentWithText:(NSString *)text
                              fontSize:(CGFloat)fontSize
                             alignment:(NSTextAlignment)alignment
                            fontWeight:(UIFontWeight)fontWeight;
+ (instancetype)dropdownComponentWithTitle:(NSString *)title
                                       key:(nullable NSString *)key
                                   options:(NSArray<NSString *> *)options
                           initialSelected:(NSInteger)initialSelected
                             changeHandler:(nullable DropdownChangeHandler)handler;
+ (instancetype)themeSelectorComponentWithTitle:(NSString *)title
                                            key:(nullable NSString *)key
                                initialSelected:(ThemeIdentifier)initialSelected;
+ (instancetype)textInputComponentWithTitle:(NSString *)title
                                        key:(nullable NSString *)key
                                placeholder:(NSString *)placeholder
                                    initial:(NSString *)initial
                              changeHandler:(nullable TextChangeHandler)handler;
+ (instancetype)buttonComponentWithTitle:(NSString *)title
                                     key:(nullable NSString *)key
                           actionHandler:(ButtonActionHandler)handler;

+ (instancetype)doubleTextInputComponentWithTitle1:(NSString *)title1
                                              key1:(nullable NSString *)key1
                                      placeholder1:(NSString *)placeholder1
                                          initial1:(NSString *)initial1
                                    changeHandler1:(nullable TextChangeHandler)handler1
                                            title2:(NSString *)title2
                                              key2:(nullable NSString *)key2
                                      placeholder2:(NSString *)placeholder2
                                          initial2:(NSString *)initial2
                                    changeHandler2:(nullable TextChangeHandler)handler2;

+ (instancetype)infoLabelComponentWithLeftText:(NSString *)leftText rightText:(NSString *)rightText;
@end

@interface MenuTab : NSObject
@property (nonatomic, strong) NSString *title;
@property (nonatomic, strong) NSMutableArray<MenuComponent *> *components;
@end

@interface SettingsView : UIView <MenuComponentDelegate, UIPickerViewDelegate, UIPickerViewDataSource, UITextFieldDelegate>
@property (nonatomic, weak, nullable) id<MenuComponentDelegate> delegate;
@property (nonatomic, strong) NSMutableArray<MenuTab *> *tabs;
@property (nonatomic, assign) NSInteger selectedTabIndex;
@property (nonatomic, strong, readonly) UIView *headerDragView;
@property (nonatomic, strong, readonly) UILabel *creditsLabel;

+ (instancetype)shared;
- (void)setCreditsText:(NSString * _Nullable)text;
- (void)show;
- (void)hide;
- (void)setupCustomGestureToShow;
- (void)addTabWithTitle:(NSString *)title;
- (void)addComponent:(MenuComponent *)component toTab:(NSUInteger)tabIndex;
- (void)reloadTabContent;
- (BOOL)boolValueForKey:(NSString *)key;
- (CGFloat)floatValueForKey:(NSString *)key;
- (NSInteger)integerValueForKey:(NSString *)key;
- (NSString * _Nullable)stringValueForKey:(NSString *)key;
- (void)applyTheme:(ThemeIdentifier)themeIdentifier;
- (ThemeIdentifier)currentThemeIdentifier;
- (void)hideViewFromCapture:(BOOL)hide;
- (void)updateValue:(id)value forKey:(NSString *)key;
- (MenuComponent * _Nullable)findComponentForKey:(NSString *)key;
@end

NS_ASSUME_NONNULL_END