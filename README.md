# Movie Translation Tracker (Myanmar)

မြန်မာဘာသာဖြင့် တစ်ပတ်စာ ဇာတ်ကားဘာသာပြန်ခ ကျသင့်ငွေ စာရင်းသွင်းရန် Flutter app ဖြစ်သည်။

## FlutLab မှာ ဖွင့်ရန်
1. FlutLab ကိုဖွင့်ပြီး **Import Project → GitHub** ကိုရွေးပါ။
2. `https://github.com/mrblank199/movies-translation-tracker-mm` ကိုထည့်ပြီး Import လုပ်ပါ။
3. **Pub get** အောင်မြင်ပြီးမှ **Run** ဖြင့် စမ်းသပ်ပါ။ Android အတွက် **Build APK** ကိုနှိပ်ပါ။

## ပါဝင်သည့်လုပ်ဆောင်ချက်များ
- တနင်္လာမှ တနင်္ဂနွေအထိ ရက်သတ္တပတ်အလိုက် စာရင်းကြည့်ခြင်း
- Supabase မှ တစ်ကြောင်းနှုန်း ရယူ/ပြင်ဆင်ခြင်း
- ဇာတ်ကားစာရင်းထည့်ခြင်း၊ ဖျက်ခြင်းနှင့် အပတ်စဉ် စုစုပေါင်းတွက်ချက်ခြင်း
- ရွေးထားသည့်အပတ်ကို UTF-8 မြန်မာစာ `.txt` အဖြစ်ထုတ်ပြီး Share လုပ်ခြင်း

## Automated build checks
GitHub Actions ရှိ `.github/workflows/flutter-ci.yml` သည် push/PR တိုင်းတွင် dependency resolve နှင့် `flutter analyze` လုပ်ပြီး Android release APK ကို build စမ်းသပ်သည်။ macOS job တွင် iOS platform files ကို Flutter ဖြင့် generate လုပ်ပြီး code signing မလိုသော iOS release build ကိုလည်း စမ်းသပ်သည်။ ဤ CI သည် error များကို စောစီးစွာဖော်ထုတ်ရန်ဖြစ်ပြီး FlutLab ၏ iOS build support ကို အာမမခံပါ။

## Supabase
လက်ရှိ `lib/main.dart` ထဲတွင် သတ်မှတ်ထားသော Project URL နှင့် anon public key ကို အသုံးပြုသည်။ `public.movie_translations` နှင့် `public.app_settings` (id = 1, rate_per_line) ဇယားများ၊ သင့်လျော်သော RLS policies နှင့် anon role permissions ရှိရန်လိုသည်။ Database မရှိသေးပါက App ကိုယ်တိုင်က ဇယားများကို အလိုအလျောက်မဖန်တီးပါ။

ဖိုင်ထုတ်ရာတွင် `/storage/emulated/0/Download/translator table/` သို့သိမ်းရန် ကြိုးစားပြီး မရပါက app documents အတွင်းရှိ `translator table` folder သို့ fallback လုပ်သည်။
