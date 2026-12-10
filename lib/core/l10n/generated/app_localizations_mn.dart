// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Mongolian (`mn`).
class AppLocalizationsMn extends AppLocalizations {
  AppLocalizationsMn([String locale = 'mn']) : super(locale);

  @override
  String get appTitle => 'WeBuddhist';

  @override
  String get sign_in => 'Нэвтрэх';

  @override
  String get logout => 'Гарах';

  @override
  String get onboarding_welcome => 'Тавтай морил';

  @override
  String get onboarding_tagline =>
      'Сурч, дадлага хийж, холбогдоорой. Өдөр бүр.';

  @override
  String get onboarding_find_peace => 'Эхлэх';

  @override
  String get onboarding_continue => 'Үргэлжлүүлэх';

  @override
  String get onboarding_first_question => 'Хэлээ сонгоно уу';

  @override
  String get onboarding_language_subtitle => 'Энэ нь аппын хэлийг тохируулна';

  @override
  String get onboarding_all_set => 'Бүх зүйл бэлэн боллоо';

  @override
  String get onboarding_all_set_description => 'Таныг хүлээж буй зүйлс:';

  @override
  String get onboarding_all_set_practice_title => 'Дадлага';

  @override
  String get onboarding_all_set_practice_body =>
      'Төлөвлөгөө, уншлага, эрх болон бясалгал';

  @override
  String get onboarding_all_set_connect_title => 'Холбогдох';

  @override
  String get onboarding_all_set_connect_body =>
      'Орон зай, арга хэмжээ, мэдээ болон чат';

  @override
  String get home_today => 'Өнөөдөр';

  @override
  String get home_overall_stats => 'Нийт статистик';

  @override
  String home_plans_count(int count) {
    return '$count Төлөвлөгөө';
  }

  @override
  String home_recitation_count(int count) {
    return '$count уншлага';
  }

  @override
  String home_practices_sessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хичээл',
      one: '1 хичээл',
    );
    return '$_temp0';
  }

  @override
  String get home_shortcut_plans => 'Төлөвлөгөө';

  @override
  String get home_chants => 'Магтаал';

  @override
  String get home_mala => 'Эрх';

  @override
  String get session_mala => 'Эрхүүд';

  @override
  String get bookmark_mala => 'Эрхүүд';

  @override
  String get bookmark_timers => 'Цаг хэмжигчид';

  @override
  String get bookmark_texts => 'Бичвэрүүд';

  @override
  String get bookmark_group_accumulation => 'Орон зайн хуримтлал';

  @override
  String get mala_add_to_practice => 'Миний дадлагад нэмэх';

  @override
  String get mala_add_mala_round => 'Эрхийн ээлж нэмэх';

  @override
  String get mala_add_rounds_title => 'Эрхийн ээлж нэмэх:';

  @override
  String get mala_add_rounds_message =>
      'Энэ аппаас гадуур хийсэн эрхийн ээлжийнхээ тоог нэмнэ үү';

  @override
  String mala_rounds_unit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rounds',
      one: 'round',
    );
    return '$_temp0';
  }

  @override
  String get mala_add_to_bookmark => 'Хавчуурга';

  @override
  String get mala_sound => 'Дуу';

  @override
  String get mala_vibration => 'Чичиргээ';

  @override
  String get mala_reset_count => 'Тооллогыг дахин тохируулах';

  @override
  String get mala_reset_title => 'Энэ эрхийг дахин тохируулах уу?';

  @override
  String get mala_reset_count_confirm =>
      'Одоогийн тооллого тэг болно, гэхдээ таны хуримтлал амьдралын нийт тоонд хадгалагдана';

  @override
  String get mala_reset_confirm => 'Дахин тохируулах';

  @override
  String get mala_action_coming_soon => 'Удахгүй';

  @override
  String mala_rounds_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ээлж',
      one: '1 ээлж',
      zero: '0 ээлж',
    );
    return '$_temp0';
  }

  @override
  String get mala_hand_layout_tooltip => 'Switch hand layout';

  @override
  String get mala_settings_section => 'Mala settings';

  @override
  String get mala_speed_normal => 'Normal';

  @override
  String get mala_show_full_mantra => 'Show full mantra';

  @override
  String mala_counter_semantics(int bead, int total, String rounds) {
    return 'Тоол $bead/$total, $rounds';
  }

  @override
  String get mala_group_accumulations => 'Уншлага нэмэх';

  @override
  String get mala_groups_section => 'Орон зай';

  @override
  String get mala_group_untitled => 'Нэргүй орон зай';

  @override
  String get mala_all_time_accumulation => 'Миний нийт хуримтлал';

  @override
  String get mala_personal_practice => 'Хувийн дадлага';

  @override
  String get mala_events_section => 'Арга хэмжээ';

  @override
  String mala_my_total(String count) {
    return 'Миний нийт: $count';
  }

  @override
  String mala_group_total(String count) {
    return 'Бүлгийн нийт: $count';
  }

  @override
  String get home_timer => 'Цаг хэмжигч';

  @override
  String get preset_timers => 'Бэлэн тохируулсан цаг';

  @override
  String get meditation_timer => 'Бясалгалын цаг хэмжигч';

  @override
  String get timer_min => 'мин';

  @override
  String get timer_finish => 'Дуусгах';

  @override
  String get timer_discard_session => 'Хичээл цуцлах';

  @override
  String get home_hello_prefix => 'Сайн байна уу, ';

  @override
  String home_share_prompt(String appName) {
    return '$appName танд таалагдаж байна уу?';
  }

  @override
  String get home_share_support =>
      'Таны дэмжлэг манай нийгэмлэгийг өсгөхөд тусалдаг';

  @override
  String get no_feature_content => 'Онцлох агуулга байхгүй байна';

  @override
  String get nav_home => 'Нүүр';

  @override
  String get nav_explore => 'Судлах';

  @override
  String get nav_learn => 'Суралцах';

  @override
  String get nav_practice => 'Дадлага';

  @override
  String get nav_settings => 'Тохиргоо';

  @override
  String get nav_connect => 'Холбогдох';

  @override
  String get nav_me => 'Би';

  @override
  String get tab_practices => 'Дадлага';

  @override
  String get text_search => 'Хайх';

  @override
  String get text_commentary => 'Тайлбар';

  @override
  String get resources => 'Нөөц';

  @override
  String get no_translation => 'Орчуулга олдсонгүй';

  @override
  String get show_more => 'Илүү ихийг харах';

  @override
  String get show_less => 'Хураах';

  @override
  String get more => 'Илүү';

  @override
  String get less => 'Бага';

  @override
  String get no_content => 'Агуулга олдсонгүй';

  @override
  String commentary_not_available_for_language(String language) {
    return '$language хэл дээрх тайлбар байхгүй';
  }

  @override
  String get loading => 'Ачааллаж байна...';

  @override
  String get save => 'Хадгалах';

  @override
  String get done => 'Болсон';

  @override
  String get my_plans => 'Миний төлөвлөгөө';

  @override
  String get browse_plans => 'Төлөвлөгөө үзэх';

  @override
  String get plan_info => 'Төлөвлөгөөний мэдээлэл';

  @override
  String get start_reading => 'Одоо дадлага хийх';

  @override
  String get tibetan => 'Төвд';

  @override
  String get sanskrit => 'Санскрит';

  @override
  String get english => 'Англи';

  @override
  String get chinese => 'Хятад';

  @override
  String get classicalChinese => 'Сонгодог хятад';

  @override
  String get pali => 'Пали';

  @override
  String get language => 'Хэл';

  @override
  String get plan_unenroll => 'Бүртгэл цуцлах';

  @override
  String get unenroll_confirmation =>
      'Та дараахаас бүртгэлээ цуцлахдаа итгэлтэй байна уу';

  @override
  String get unenroll_message =>
      'Таны ахиц бүрмөсөн устах бөгөөд сэргээх боломжгүй';

  @override
  String get practice_plan =>
      'Өдөр тутмын дадлага бий болго. Өөрт тохирохыг олж судал.';

  @override
  String get search_plans => 'Төлөвлөгөө хайх...';

  @override
  String get search_for_plans => 'Төлөвлөгөө хайх';

  @override
  String get no_plans_found => 'Төлөвлөгөө олдсонгүй';

  @override
  String get no_days_available => 'Өдөр олдсонгүй';

  @override
  String get recitations_search => 'Уншлага хайх...';

  @override
  String get recitations_search_for => 'Уншлага хайх';

  @override
  String get recitations_no_found => 'Уншлага олдсонгүй';

  @override
  String get recitations_no_content => 'Уншлага байхгүй байна';

  @override
  String get chant_book_new_title => 'Шинэ магтаалын ном';

  @override
  String get my_recitation_collection_next => 'Дараах';

  @override
  String get my_recitation_collection_create => 'Үүсгэх';

  @override
  String get my_recitation_collection_change_title => 'Гарчиг өөрчлөх';

  @override
  String get my_recitation_collection_change => 'Өөрчлөх';

  @override
  String get my_recitation_collection_add_chants => 'Уншлага нэмэх';

  @override
  String get my_recitation_collection_search_chants => 'Уншлага хайх';

  @override
  String get chant_book_add_to => 'Магтаалын номд нэмэх';

  @override
  String get chant_book_edit => 'Магтаалын ном засах';

  @override
  String get chant_book_delete => 'Магтаалын ном устгах';

  @override
  String get chant_book_delete_title => 'Магтаалын номыг устгах уу?';

  @override
  String get chant_book_delete_message =>
      'Энэ магтаалын ном бүрмөсөн устгагдана';

  @override
  String get chant_book_fallback_title => 'Магтаалын ном';

  @override
  String get chant_book_your_books => 'Таны магтаалын номууд';

  @override
  String get chant_book_name_hint => 'Магтаалын номын нэр';

  @override
  String chant_book_added_to(String book) {
    return '$book-д нэмэгдлээ';
  }

  @override
  String get chant_book_view => 'Харах';

  @override
  String get chant_book_only_you => 'Зөвхөн та';

  @override
  String get chant_book_private_note => 'Таны магтаалын номууд хувийнх';

  @override
  String get chant_book_status_draft => 'Ноорог';

  @override
  String get chant_book_status_draft_note => 'Зөвхөн админууд харах боломжтой';

  @override
  String get chant_book_status_members => 'Зөвхөн гишүүд';

  @override
  String chant_book_status_members_note(String spaceName) {
    return '$spaceName-ийн гишүүд';
  }

  @override
  String get chant_book_status_members_note_no_space => 'Энэ орон зайн гишүүд';

  @override
  String get chant_book_status_everyone => 'Бүгд';

  @override
  String get chant_book_status_everyone_note =>
      'WeBuddhist дээрх хэн ч олох боломжтой';

  @override
  String chant_book_add_chants_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count уншлага нэмэх',
      zero: 'Уншлага нэмэх',
    );
    return '$_temp0';
  }

  @override
  String get chant_book_add_to_label => 'Нэмэх газар';

  @override
  String get chant_book_just_me => 'Зөвхөн би';

  @override
  String chant_book_suggested_name(String chant) {
    return '$chant магтаалын ном';
  }

  @override
  String get chant_book_remove_chant_short => 'Уншлагыг хасах';

  @override
  String chant_book_removed_chant(String chant) {
    return '$chant-г хаслаа';
  }

  @override
  String chant_book_empty_title(String name) {
    return '$name хоосон болно';
  }

  @override
  String get chant_book_empty_message =>
      'Магтаалын номыг устгах эсвэл дараа уншлага нэмэхээр үлдээнэ үү. Устгасныг буцаах боломжгүй.';

  @override
  String get chant_book_keep_it => 'Үлдээх';

  @override
  String get chant_book_save_failed =>
      'Хадгалж чадсангүй. Холболтоо шалгана уу.';

  @override
  String get chant_book_no_chants_yet => 'Одоогоор уншлага алга';

  @override
  String get chant_book_change => 'Өөрчлөх';

  @override
  String get chant_book_who_can_see => 'Хэн харах вэ';

  @override
  String chant_book_visible_members_toast(String spaceName) {
    return '$spaceName-ийн гишүүд одоо харах боломжтой';
  }

  @override
  String get chant_book_visible_members_toast_no_space =>
      'Гишүүд одоо харах боломжтой';

  @override
  String get chant_book_visible_everyone_toast =>
      'WeBuddhist дээрх хэн ч одоо олох боломжтой';

  @override
  String get chant_book_visible_draft_toast =>
      'Одоо зөвхөн админууд харах боломжтой';

  @override
  String chant_book_delete_named_title(String name) {
    return '$name-г устгах уу?';
  }

  @override
  String get chant_book_delete_space_message =>
      'Уншлага, аудио нь санд үлдэнэ. Үүнийг буцаах боломжгүй.';

  @override
  String get chant_book_audio => 'Аудио';

  @override
  String get chant_book_add_audio => 'Аудио нэмэх';

  @override
  String get chant_book_update_audio => 'Аудио шинэчлэх';

  @override
  String get chant_book_default_voice => 'Үндсэн дуу хоолой';

  @override
  String get chant_book_choose_default => 'Үндсэнийг сонгох';

  @override
  String get chant_book_default_badge => 'Үндсэн';

  @override
  String chant_book_now_default(String name) {
    return '$name одоо үндсэн боллоо';
  }

  @override
  String chant_book_audio_limit(int count) {
    return 'Нэг уншлагад дээд тал нь $count бичлэг байж болно';
  }

  @override
  String get chant_book_no_recordings => 'Энэ орон зайд одоогоор бичлэг алга';

  @override
  String get chant_book_upload_audio => 'Аудио байршуулах';

  @override
  String chant_book_uploading(int percent) {
    return 'Байршуулж байна… $percent%';
  }

  @override
  String get chant_book_upload_failed =>
      'Байршуулж чадсангүй · Дахин оролдохын тулд дарна уу';

  @override
  String chant_book_upload_too_large(int max) {
    return '$max MB-аас бага файл сонгоно уу';
  }

  @override
  String get chant_book_upload_wrong_type =>
      'MP3, M4A, WAV, AAC эсвэл OGG файл сонгоно уу';

  @override
  String chant_book_audio_added_to_space(String spaceName) {
    return '$spaceName-ийн аудиод нэмлээ';
  }

  @override
  String get chant_book_recording_name_hint => 'Бичлэгийн нэр';

  @override
  String get chant_book_remove_file => 'Файлыг хасах';

  @override
  String get chant_book_yours => 'Таны магтаалын ном';

  @override
  String get chant_book_start => 'Эхлэх';

  @override
  String get chant_book_read_along => 'хамт унших';

  @override
  String get chant_book_remove_chant => 'Магтаалын номоос хасах';

  @override
  String get chant_book_remove_chant_title => 'Магтаалыг хасах уу?';

  @override
  String chant_book_remove_chant_message(String chant) {
    return '\"$chant\" энэ магтаалын номоос хасагдана';
  }

  @override
  String get chant_book_remove => 'Хасах';

  @override
  String get chant_book_change_cover => 'Хавтас солих';

  @override
  String get chant_book_cover_image => 'Хавтасны зураг';

  @override
  String get chant_book_rename => 'Магтаалын номын нэр солих';

  @override
  String get chant_book_reorder_chant => 'Дарааллыг өөрчлөхийн тулд чирэх';

  @override
  String get chant_book_chant_options => 'Магтаалын сонголтууд';

  @override
  String chant_book_share_message(String name) {
    return 'WeBuddhist дээрх миний магтаалын ном \"$name\":';
  }

  @override
  String get my_recitation_collection_unavailable => 'Цаашид боломжгүй';

  @override
  String my_recitation_collection_chant_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count уншлага',
      one: '1 уншлага',
      zero: '0 уншлага',
    );
    return '$_temp0';
  }

  @override
  String my_recitation_collection_chant_count_owner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count уншлага • би',
      one: '1 уншлага • би',
      zero: '0 уншлага • би',
    );
    return '$_temp0';
  }

  @override
  String get chant_book_bookmarks_empty_title =>
      'Хараахан магтаалын ном хавчуургалаагүй байна';

  @override
  String get chant_book_bookmarks_empty_subtitle =>
      'Энд хадгалахын тулд магтаалын ном хавчуургалаарай';

  @override
  String get notification_allow_title => 'Мэдэгдэл зөвшөөрөх';

  @override
  String get notification_allow_subtitle_disabled =>
      'Зөвшөөрөл шаардлагатай. Тохиргоо хэсэгт олгохын тулд дарна уу';

  @override
  String get notification_snack_permission_denied =>
      'Мэдэгдэл хаагдсан байна. Тохиргоо хэсэгт идэвхжүүлнэ үү';

  @override
  String get notification_snack_disable_alarms_in_settings =>
      'Тохиргоо хэсэгт сэрүүлэг ба сануулгыг унтраана уу';

  @override
  String get notification_allow_subtitle_on =>
      'WeBuddhist-ийн сануулга болон шинэчлэлтүүд';

  @override
  String get notification_allow_subtitle_off =>
      'Унтраалттай. Сануулга, шинэчлэлт авахын тулд асаана уу.';

  @override
  String get notification_section_practice => 'Дадлага';

  @override
  String get notification_section_connect => 'Холбогдох';

  @override
  String get notification_row_plans => 'Төлөвлөгөө';

  @override
  String get notification_row_chants => 'Уншлага';

  @override
  String get notification_row_mala => 'Эрхи ба хуримтлал';

  @override
  String get notification_row_timer => 'Таймер';

  @override
  String get notification_row_group_posts => 'Орон зайн нийтлэл';

  @override
  String get notification_row_group_chats => 'Орон зайн чат';

  @override
  String get notification_row_my_prayer_requests => 'Миний залбирлын хүсэлтүүд';

  @override
  String get notification_row_others_prayer_requests =>
      'Бусдын залбирлын хүсэлтүүд';

  @override
  String get profile_default_bio => 'WeBuddhist-д тавтай морил';

  @override
  String get profile_guest_title => 'Зочин хэрэглэгч';

  @override
  String get profile_guest_subtitle => 'Та зочноор үзэж байна';

  @override
  String get profile_guest_benefits_header => 'Нээхийн тулд нэвтэрнэ үү:';

  @override
  String get profile_guest_benefit_save_progress => 'Ахицаа хадгалах';

  @override
  String get profile_guest_benefit_personalized => 'Хувийн тохируулсан агуулга';

  @override
  String get profile_guest_benefit_notifications => 'Тусгай мэдэгдэл';

  @override
  String get auth_drawer_title => 'Үргэлжлүүлэхийн тулд нэвтэрнэ үү';

  @override
  String get auth_drawer_subtitle =>
      'Хаана ч явсан, аль ч төхөөрөмж дээр дадлагаа үргэлжлүүл';

  @override
  String get routine_delete_block_message =>
      'Цагийн блок болон доторх бүх зүйл устгагдана';

  @override
  String get something_went_wrong => 'Алдаа гарлаа. Дахин оролдоно уу';

  @override
  String get onboarding_tradition_title =>
      'Та Бурхан багшийн сургаалийг хэрхэн дагадаг вэ?';

  @override
  String get onboarding_tradition_subtitle =>
      'Агуулгадаа нэг буюу хэд хэдэн уламжлал сонгоно уу. Та үүнийг хүссэн үедээ Тохиргоо хэсэгт өөрчилж болно.';

  @override
  String get onboarding_tradition_show_all_title => 'Бүгдийг харуулах';

  @override
  String get onboarding_live_events_title => 'Ongoing Events:';

  @override
  String get onboarding_live_events_subtitle => 'Tap an event to join.';

  @override
  String get onboarding_live_events_live_now => 'Live now';

  @override
  String get onboarding_live_events_maybe_later => 'Maybe later';

  @override
  String get onboarding_live_events_empty =>
      'No events are live right now. You can find events later in Connect.';

  @override
  String get onboarding_live_events_join_failed =>
      'Couldn\'t join this event. Please try again.';

  @override
  String get plan_go_to_practice => 'Дадлага руу очих';

  @override
  String get plan_starts_soon_title => 'Удахгүй эхэлнэ';

  @override
  String get plan_joining_late_title => 'Эхлэх огнооны дараа нэгдэж байна';

  @override
  String get got_it => 'Ойлголоо';

  @override
  String get plan_no_tasks_error => 'Даалгавруудыг ачаалах боломжгүй';

  @override
  String get plan_day_tasks_load_error => 'Даалгавруудыг ачаалах боломжгүй';

  @override
  String get plans_empty_title => 'Удахгүй илүү ихийг нэмнэ';

  @override
  String get plans_empty_subtitle =>
      'Манай сан өргөжиж байна. Удахгүй дахин шалгаарай.';

  @override
  String get find_plans_load_error =>
      'Ачаалах боломжгүй.\nХолболтоо шалгаад дахин оролдоно уу';

  @override
  String get connect_subtitle => 'Бүлгээ олж, хамтдаа дадлага хийгээрэй';

  @override
  String get discover_groups => 'Бүлэг хайх';

  @override
  String get my_groups => 'Миний орон зайнууд';

  @override
  String get see_all => 'Бүгдийг харах';

  @override
  String get see_more => 'See more';

  @override
  String get connect_groups_load_error =>
      'Бүлгүүдийг ачаалах боломжгүй.\nХолболтоо шалгаад дахин оролдоно уу';

  @override
  String get connect_groups_empty_title => 'Одоогоор бүлэг алга';

  @override
  String get connect_tab_feed => 'Мэдээ';

  @override
  String get connect_tab_events => 'Арга хэмжээ';

  @override
  String get connect_tab_practices => 'Дадлага';

  @override
  String get connect_tab_groups => 'Орон зай';

  @override
  String get connect_landing_title => 'Connect with your Buddhist community';

  @override
  String get connect_looking_for => 'Хайж буй';

  @override
  String get connect_sort_spaces => 'Орон зайг эрэмбэлэх';

  @override
  String get connect_sort_popular => 'Алдартай';

  @override
  String get connect_sort_newly_added => 'Шинээр нэмэгдсэн';

  @override
  String get connect_sort_most_active => 'Хамгийн идэвхтэй';

  @override
  String get connect_find_your_space => 'Орон зайгаа олоорой';

  @override
  String connect_no_spaces_match(String query) {
    return '\"$query\"-д тохирох орон зай олдсонгүй';
  }

  @override
  String get connect_your_spaces => 'Таны орон зайнууд';

  @override
  String get connect_segment_my => 'Таны орон зай';

  @override
  String get connect_segment_discover => 'Судлах';

  @override
  String get connect_empty_discover_events => 'Судлах арга хэмжээ алга';

  @override
  String get connect_empty_discover_feed => 'Судлах зүйл алга';

  @override
  String get connect_empty_discover_groups => 'Судлах орон зай алга';

  @override
  String get connect_all_groups => 'Бүх орон зай';

  @override
  String get connect_my_empty_feed_title => 'Шинэ мэдээ алга';

  @override
  String get connect_my_empty_events_title => 'Товлосон арга хэмжээ алга';

  @override
  String get connect_my_empty_groups_title => 'Одоогоор бүлэг алга';

  @override
  String get connect_my_empty_feed_subtitle =>
      'Таны орон зайнууд шинэ зүйл хуваалцаагүй байна';

  @override
  String get connect_my_empty_events_subtitle =>
      'Таны орон зайнууд арга хэмжээ товлоогүй байна';

  @override
  String get connect_my_empty_groups_subtitle =>
      'Та одоогоор ямар ч бүлэгт нэгдээгүй байна. Хамтдаа дадлага хийх нийгэмлэгүүдийг судлаарай.';

  @override
  String get connect_my_empty_feed_browse =>
      'Бусад орон зайн хуваалцсаныг үзэх';

  @override
  String get connect_my_empty_events_browse => 'Нээлттэй арга хэмжээг үзэх';

  @override
  String connect_comment_replying_to(String handle) {
    return '@$handle-д хариулж байна';
  }

  @override
  String get connect_comment_hint => 'Та үүнийг юу гэж бодож байна?';

  @override
  String get connect_comment_reply_hint => 'Хариу бичих...';

  @override
  String get connect_comment_reply => 'Хариулах';

  @override
  String get connect_comment_delete_title => 'Сэтгэгдлийг устгах уу?';

  @override
  String get connect_comment_delete_message =>
      'Энэ сэтгэгдэл бүрмөсөн устгагдана';

  @override
  String get connect_comment_delete_failed => 'Сэтгэгдлийг устгаж чадсангүй';

  @override
  String connect_post_comments_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сэтгэгдэл',
      one: '1 сэтгэгдэл',
    );
    return '$_temp0';
  }

  @override
  String get connect_post_comments_empty =>
      'Одоогоор сэтгэгдэл алга. Яриаг эхлүүлээрэй';

  @override
  String get connect_post_media_viewer_hint =>
      'Томруулахын тулд чимхэх эсвэл хоёр товшино уу · дараагийн зураг руу шилжихийн тулд гүйлгэнэ үү';

  @override
  String get connect_online => 'Онлайн';

  @override
  String get connect_ended => 'Ended';

  @override
  String connect_ended_on(String date) {
    return 'Ended $date';
  }

  @override
  String get home_group_events => 'Онцлох арга хэмжээ';

  @override
  String get home_community_feed => 'From the community';

  @override
  String get home_poems => 'Шүлэг';

  @override
  String get poems_load_error =>
      'Шүлгүүдийг ачаалах боломжгүй.\nХолболтоо шалгаад дахин оролдоно уу';

  @override
  String get poems_empty => 'Одоогоор шүлэг байхгүй. Удахгүй дахин шалгаарай.';

  @override
  String get connect_events_filter_all => 'Бүгд';

  @override
  String get connect_events_filter_in_person => 'Биечлэн';

  @override
  String get connect_events_filter_empty_online => 'Онлайн арга хэмжээ алга';

  @override
  String get connect_events_filter_empty_in_person =>
      'Биечлэн оролцох арга хэмжээ байхгүй';

  @override
  String get connect_events_filter_hybrid => 'Хосолсон';

  @override
  String get connect_events_filter_empty_hybrid =>
      'Хосолмол арга хэмжээ байхгүй';

  @override
  String get connect_event_fallback_title => 'Арга хэмжээ';

  @override
  String get connect_group_fallback_title => 'Орон зай';

  @override
  String get connect_event_participation_prompt =>
      'Та хэрхэн оролцож байна вэ?';

  @override
  String get connect_event_practice_in_person => 'Биечлэн дадлага хийх';

  @override
  String get connect_event_practice_online => 'Онлайнаар дадлага хийх';

  @override
  String get connect_event_view_in_person => 'Биечлэн харах';

  @override
  String get connect_event_view_online => 'Онлайнаар харах';

  @override
  String get connect_event_accumulation_online => 'Online';

  @override
  String get connect_event_accumulation_in_person => 'In-person';

  @override
  String get connect_event_has_ended => 'This event has ended';

  @override
  String get connect_event_join_to_practice =>
      'Дадлага хийхийн тулд арга хэмжээнд нэгдэнэ үү';

  @override
  String get connect_event_leave => 'Арга хэмжээнээс гарах';

  @override
  String get connect_event_leave_confirm_title =>
      'Энэ арга хэмжээнээс гарах уу?';

  @override
  String connect_event_leave_confirm_message(String title) {
    return 'Та $title-д цаашид оролцохгүй. Та арга хэмжээг үзэх боломжтой хэвээр байх бөгөөд хүссэн үедээ дахин оролцож болно.';
  }

  @override
  String connect_event_participants_attending(int count) {
    return '$count оролцогч';
  }

  @override
  String connect_event_participants_attended(int count) {
    return '$count attended';
  }

  @override
  String get connect_event_participants_empty => 'Одоогоор оролцогч алга';

  @override
  String get connect_event_organizer => 'Зохион байгуулагч';

  @override
  String get connect_event_tab_videos => 'Бичлэгүүд';

  @override
  String get connect_event_tab_about => 'Тухай';

  @override
  String get connect_event_links_title => 'Үйл явдлын дэлгэрэнгүй мэдээлэл';

  @override
  String get connect_event_date_tba => 'Огноог дараа зарлана';

  @override
  String get connect_event_when => 'Хэзээ';

  @override
  String get connect_event_where => 'Хаана';

  @override
  String get connect_event_tab_accumulations => 'Хуримтлал';

  @override
  String get connect_event_add_recitations => 'Уншлага нэмэх';

  @override
  String get connect_event_add_recitations_message =>
      'Шууд дамжуулалттай хамт эсвэл энэ аппын гадуур хийсэн уншлагуудаа нэмэх';

  @override
  String get connect_event_every_day => 'Өдөр бүр';

  @override
  String connect_event_every_weekday(String weekday) {
    return '$weekday бүр';
  }

  @override
  String get connect_event_every_month => 'Сар бүр';

  @override
  String connect_event_every_date(String date) {
    return '$date бүр';
  }

  @override
  String get connect_event_about_empty =>
      'Арга хэмжээний мэдээлэл одоогоор алга';

  @override
  String get search_groups => 'Орон зай хайх';

  @override
  String get search_for_groups => 'Орон зай хайх';

  @override
  String get no_groups_found => 'Тохирох орон зай олдсонгүй';

  @override
  String get explore_coming_soon_subtitle =>
      'Дадлага, сургаал, нийгэмлэгийн арга хэмжээг нээх онцгой орчин';

  @override
  String get learn_coming_soon_subtitle =>
      'Өдөр тутмын амьдралд тохируулан зохиосон таны хувийн судлах төлөвлөгөө';

  @override
  String get creator_featured_plan => 'Онцлох төлөвлөгөө';

  @override
  String get home_no_series_found => 'Цуврал олдсонгүй';

  @override
  String get home_no_tags_found => 'Шошго олдсонгүй';

  @override
  String get home_celebrated_by => 'Тэмдэглэдэг:';

  @override
  String get reader_font_size_tooltip => 'Үсгийн хэмжээ';

  @override
  String get reader_versions_load_error => 'Хувилбаруудыг ачаалж чадсангүй';

  @override
  String get reader_languages_load_error => 'Хэлүүдийг ачаалж чадсангүй';

  @override
  String reader_no_versions_in_language(String language) {
    return '$language хэл дээр хувилбар байхгүй';
  }

  @override
  String get reader_no_languages => 'Энэ бичвэрт хэл байхгүй';

  @override
  String get reader_license => 'Лиценз';

  @override
  String get text_search_hint => 'Хайхын тулд бичнэ үү';

  @override
  String get text_search_press_button => 'Хайхын тулд хайх товчийг дарна уу';

  @override
  String get text_search_error => 'Хайлт хийх боломжгүй.\nДахин оролдоно уу';

  @override
  String get create_image_share_error =>
      'Хуваалцах боломжгүй. Дахин оролдоно уу';

  @override
  String get my_plans_sign_in_prompt =>
      'Төлөвлөгөөгөө харахын тулд нэвтэрнэ үү';

  @override
  String plan_starts_soon_message(String date) {
    return '$date-нд эхэлнэ. Та одоо агуулгыг үзэж болно';
  }

  @override
  String plan_joining_late_message(String date) {
    return '$date-нд эхэлсэн. Өмнөх өдрүүдийн даалгавруудыг чөлөөтэй гүйцэтгэж болно';
  }

  @override
  String get select_language => 'Хэл сонгох';

  @override
  String get logout_confirmation => 'Та гарахдаа итгэлтэй байна уу?';

  @override
  String get cancel => 'Цуцлах';

  @override
  String get copy => 'Хуулах';

  @override
  String get copied => 'Хууллаа';

  @override
  String get share => 'Хуваалцах';

  @override
  String get bookmark => 'Хавчууруулга';

  @override
  String get collection_audio_versions => 'Audio versions';

  @override
  String get playback_speed => 'Playback speed';

  @override
  String get author => 'Зохиогч';

  @override
  String get plans_created => 'Үүсгэсэн төлөвлөгөөнүүд';

  @override
  String get ai_confirm => 'Баталгаажуулах';

  @override
  String search_no_results(String query) {
    return '\"$query\"-д тохирох үр дүн олдсонгүй';
  }

  @override
  String get search_all => 'Бүгд';

  @override
  String get common_ok => 'За';

  @override
  String get comingSoonHeadline => 'Удахгүй';

  @override
  String get routine_title => 'Миний дадлагууд';

  @override
  String routine_block_default_title(String title, int count) {
    return '$title +$count бусад';
  }

  @override
  String get bookmarks => 'Хавчуурга';

  @override
  String get routine_empty_title => 'Дадлагууд';

  @override
  String get routine_edit => 'Засах';

  @override
  String get routine_empty_description =>
      'Хэвшилдээ нэмэхийн тулд илүү олон сургаал, дадлагыг судал';

  @override
  String get routine_build => 'Хэвшлээ бий болго';

  @override
  String get routine_add_session => 'Дадлагад нэмэх';

  @override
  String get routine_edit_title => 'Хэвшлээ засах';

  @override
  String get routine_delete_block => 'Блок хасах';

  @override
  String get routine_session_title_hint => 'Гарчиг...';

  @override
  String get routine_expand_all => 'Бүгдийг дэлгэх';

  @override
  String get routine_collapse_all => 'Бүгдийг хураах';

  @override
  String get routine_add_plan => 'Төлөвлөгөө нэмэх';

  @override
  String get routine_add_recitation => 'Уншлага нэмэх';

  @override
  String get routine_add_plan_to_routine => 'Хэвшилд нэмэх';

  @override
  String get routine_load_error =>
      'Ачаалах боломжгүй. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String get routine_empty_block_title_singular => 'Хоосон цагийн блок';

  @override
  String routine_empty_block_title_plural(int count) {
    return 'Хоосон цагийн блокууд ($count)';
  }

  @override
  String get routine_empty_block_message_singular =>
      'Энэ цагийн блок хоосон байна. Зүйл нэмэх үү, эсвэл хэвшлээсээ хасах уу?';

  @override
  String routine_empty_block_message_plural(int count) {
    return '$count цагийн блок хоосон байна. Зүйл нэмэх үү, эсвэл хэвшлээсээ хасах уу?';
  }

  @override
  String get routine_empty_block_add_items => 'Зүйл нэмэх';

  @override
  String get routine_empty_block_delete_singular => 'Блок хасах';

  @override
  String get routine_empty_block_delete_plural => 'Блокууд хасах';

  @override
  String get routine_notification_title => 'Дадлагыг зуршил болго';

  @override
  String get routine_notification_description =>
      'Бид танд дадлага хийхийг сануулахын тулд мэдэгдэл зөвшөөрнө үү';

  @override
  String get routine_notification_enable => 'Мэдэгдэл идэвхжүүлэх';

  @override
  String get routine_notification_skip => 'Алгасах';

  @override
  String routine_time_adjusted(String time, int gap) {
    return '$time болгон тохируулсан ($gap мин доод зай)';
  }

  @override
  String get routine_add_block_label => 'Цагийн блок';

  @override
  String get continueWithGoogle => 'Google-ээр үргэлжлүүлэх';

  @override
  String get continueWithApple => 'Apple-ээр үргэлжлүүлэх';

  @override
  String get continueWithPhone => 'Утсаар үргэлжлүүлэх';

  @override
  String get login_last_used => 'Сүүлд ашигласан';

  @override
  String get phone_login_title => 'Утасны дугаараа оруулна уу';

  @override
  String get phone_login_subtitle =>
      'Таныг мөн эсэхийг баталгаажуулахын тулд бид танд код илгээнэ.';

  @override
  String get phone_login_number_hint => 'Утасны дугаар';

  @override
  String get phone_login_country_search => 'Улс хайх';

  @override
  String get phone_login_send_code => 'Код илгээх';

  @override
  String get phone_login_code_title => 'Кодоо оруулна уу';

  @override
  String phone_login_code_subtitle(String phoneNumber) {
    return 'Бид $phoneNumber дугаар руу 6 оронтой код илгээлээ.';
  }

  @override
  String get phone_login_code_hint => '6 оронтой код';

  @override
  String get phone_login_verify => 'Баталгаажуулах';

  @override
  String get phone_login_resend => 'Кодыг дахин илгээх';

  @override
  String phone_login_resend_in(int seconds) {
    return '$seconds секундын дараа кодыг дахин илгээх';
  }

  @override
  String get phone_login_change_number => 'Дугаар солих';

  @override
  String get login_error_invalid_phone => 'Зөв утасны дугаар оруулна уу.';

  @override
  String get login_error_invalid_code =>
      'Код буруу байна. Шалгаад дахин оролдоно уу.';

  @override
  String get login_error_code_expired =>
      'Кодын хугацаа дууссан. Шинэ код авна уу.';

  @override
  String get login_error_too_many_requests =>
      'Хэт олон удаа оролдлоо. Дараа дахин оролдоно уу.';

  @override
  String get login_error_network =>
      'Интернэт холболтоо шалгаад дахин оролдоно уу.';

  @override
  String get login_error_email_not_verified =>
      'Энэ бүртгэлийн имэйл хаяг баталгаажаагүй байна. Үйлчилгээ үзүүлэгчээрээ баталгаажуулаад дахин оролдоно уу.';

  @override
  String get login_error_generic => 'Нэвтэрч чадсангүй. Дахин оролдоно уу.';

  @override
  String get exploreAsGuest => 'Зочноор судлах';

  @override
  String get signIn => 'Нэвтрэх';

  @override
  String get profileError => 'Профайл ачаалахад алдаа гарлаа';

  @override
  String get profileTitle => 'Профайл';

  @override
  String get notLoggedIn => 'Нэвтрээгүй байна';

  @override
  String get retry => 'Дахин оролдох';

  @override
  String get back => 'Буцах';

  @override
  String get delete => 'Устгах';

  @override
  String get close => 'Хаах';

  @override
  String get tryAgain => 'Дахин оролдох';

  @override
  String get pleaseTryAgain => 'Дахин оролдоно уу';

  @override
  String get error => 'Алдаа';

  @override
  String get anonymous => 'Нэргүй';

  @override
  String get noContentAvailable => 'Агуулга байхгүй байна';

  @override
  String get unableToLoad =>
      'Ачаалах боломжгүй. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String get reader_not_translated => 'Орчуулаагүй';

  @override
  String get error_offline_title => 'Холболт алга';

  @override
  String get error_server_title => 'Одоогоор ачаалах боломжгүй';

  @override
  String get reader_error_server_message =>
      'Энэ эхийг одоогоор ачаалах боломжгүй. Дараа дахин оролдоно уу.';

  @override
  String get chants_error_server_message =>
      'Магтаалуудыг одоогоор ачаалах боломжгүй. Дараа дахин оролдоно уу.';

  @override
  String get somethingWrong =>
      'Алдаа гарлаа. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String get source => 'Эх сурвалж';

  @override
  String get noTasks => 'Даалгавар байхгүй байна';

  @override
  String get taskNotFound => 'Даалгавар олдсонгүй';

  @override
  String get updateTaskError => 'Даалгаврын төлөвийг шинэчлэх боломжгүй';

  @override
  String get enrollError =>
      'Бүртгэх боломжгүй байна. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String unenrollSuccess(String planTitle) {
    return 'Та $planTitle-аас бүртгэлээ цуцаллаа';
  }

  @override
  String get unenrollError =>
      'Бүртгэл цуцлах боломжгүй байна. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String get unenrollGenericError =>
      'Алдаа гарлаа. Холболтоо шалгаад дахин оролдоно уу';

  @override
  String get notFound =>
      'Энэ нь цаашид байхгүй болсон. Шинэчлэхийн тулд хэвшлээ засна уу';

  @override
  String get noTimeSlot => 'Сул цагийн зай байхгүй. Эхлээд блок хасаж үзнэ үү';

  @override
  String maxBlocks(int max) {
    return 'Дээд тал нь $max цагийн блокт хүрсэн';
  }

  @override
  String get duplicateItem => 'Энэ зүйл аль хэдийн блокт байна';

  @override
  String get removeItem => 'Зүйл хасах уу?';

  @override
  String removeConfirmation(String itemName) {
    return '\"$itemName\" энэ блокоос хасагдана';
  }

  @override
  String shareError(String error) {
    return 'Хуваалцах боломжгүй. Дахин оролдоно уу';
  }

  @override
  String get captureError => 'QR кодыг авч чадсангүй. Дахин оролдоно уу';

  @override
  String get qrShareError =>
      'QR кодыг хуваалцах боломжгүй. Дараа дахин оролдоно уу';

  @override
  String errorDetail(String error) {
    return 'Алдаа: $error';
  }

  @override
  String missedDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count өдөр алгассан',
      one: '1 өдөр алгассан',
      zero: '0 өдөр алгассан',
    );
    return '$_temp0';
  }

  @override
  String get plan_status_on_track => 'Хэвийн явж байна!';

  @override
  String get start_now => 'Одоо эхлэх';

  @override
  String get plan_enroll => 'Бүртгүүлэх';

  @override
  String get root_text => 'Үндсэн бичвэр';

  @override
  String get version => 'Хувилбарууд';

  @override
  String get reader_languages_title => 'Хэлүүд';

  @override
  String get reader_sections_title => 'Бүлгүүд';

  @override
  String get reader_original_label => 'Эх';

  @override
  String get reader_translation_label => 'Орчуулга';

  @override
  String get version_not_available => 'Байхгүй';

  @override
  String series_stats(int planCount, int totalDays) {
    return '$planCount БҮЛЭГ · $totalDays ӨДӨР';
  }

  @override
  String get force_update_title => 'Шинэчлэл шаардлагатай';

  @override
  String get force_update_message =>
      'Аппын шинэ хувилбар гарсан. Үргэлжлүүлэхийн тулд шинэчлэнэ үү';

  @override
  String get force_update_button => 'Одоо шинэчлэх';

  @override
  String get settings_section_personalisation => 'ХУВИЙН ТОХИРГОО';

  @override
  String get settings_section_more => 'БУСАД';

  @override
  String get settings_section_account => 'БҮРТГЭЛ';

  @override
  String get settings_edit_profile => 'Профайл засах';

  @override
  String get settings_signed_in_with_google => 'Signed in with Google';

  @override
  String get settings_signed_in_with_apple => 'Signed in with Apple';

  @override
  String get settings_signed_in_with_phone => 'Signed in with phone number';

  @override
  String get settings_signed_in_as => 'Signed in as';

  @override
  String get settings_theme => 'Загвар';

  @override
  String get settings_notification_row => 'Мэдэгдэл';

  @override
  String get settings_feedback_row => 'Санал хүсэлт';

  @override
  String get edit_profile_title => 'Профайл засах';

  @override
  String get edit_profile_save => 'Хадгалах';

  @override
  String get edit_profile_display_name => 'Харагдах нэр';

  @override
  String get edit_profile_bio => 'Танилцуулга';

  @override
  String get edit_profile_bio_hint =>
      'Өөрийнхөө тухай бага зэрэг хуваалцана уу';

  @override
  String get edit_profile_delete_account => 'Бүртгэл устгах';

  @override
  String get edit_profile_photo_not_uploaded => 'Зураг байршуулаагүй';

  @override
  String get edit_profile_photo_too_large =>
      'Зураг хэт том байна. 1 МБ-аас бага зураг сонгоод дахин оролдоно уу';

  @override
  String get edit_profile_photo_upload_failed =>
      'Зургийг тань байршуулж чадсангүй. Дахин оролдоно уу';

  @override
  String get edit_profile_choose_from_library => 'Сангаас сонгох';

  @override
  String get edit_profile_take_photo => 'Зураг авах';

  @override
  String get edit_profile_offline =>
      'Та офлайн байна. Интернэтэд холбогдоод дахин оролдоно уу';

  @override
  String get edit_profile_save_failed =>
      'Таны өөрчлөлтийг хадгалж чадсангүй. Дахин оролдоно уу';

  @override
  String get edit_profile_traditions => 'Уламжлал';

  @override
  String get edit_profile_choose_traditions => 'Уламжлалаа сонгоно уу';

  @override
  String get edit_profile_tradition_remove_failed =>
      'Уламжлалыг устгаж чадсангүй. Дахин оролдоно уу';

  @override
  String get edit_profile_tradition_save_failed =>
      'Уламжлалыг хадгалж чадсангүй. Дахин оролдоно уу';

  @override
  String get username_label => 'Хэрэглэгчийн нэр';

  @override
  String get username_taken =>
      'Энэ нэрийг хэн нэгэн аль хэдийн ашигласан байна';

  @override
  String get username_available_label => 'Боломжтой:';

  @override
  String get username_check_error =>
      'Хэрэглэгчийн нэрийг шалгах боломжгүй. Дахин оролдоно уу';

  @override
  String get username_invalid_format => 'Хэрэглэгчийн нэрийн формат буруу';

  @override
  String get username_min_length =>
      'Хэрэглэгчийн нэр дор хаяж 3 тэмдэгт байх ёстой';

  @override
  String get username_max_length =>
      'Хэрэглэгчийн нэр 30 тэмдэгт буюу түүнээс бага байх ёстой';

  @override
  String get username_no_spaces => 'Хэрэглэгчийн нэр зай агуулж болохгүй';

  @override
  String get username_invalid_chars => 'Зөвхөн үсэг, тоо, _ . - зөвшөөрөгдөнө';

  @override
  String get username_must_start_alphanumeric =>
      'Хэрэглэгчийн нэр үсэг эсвэл тоогоор эхлэх ёстой';

  @override
  String get username_must_end_alphanumeric =>
      'Хэрэглэгчийн нэр үсэг эсвэл тоогоор төгсөх ёстой';

  @override
  String get person_name_min_length => 'Дор хаяж 1 тэмдэгт байх ёстой';

  @override
  String get person_name_max_length =>
      '50 тэмдэгт эсвэл түүнээс бага байх ёстой';

  @override
  String get person_name_invalid_chars =>
      'Зөвхөн үсэг, зай, зурааст (-) ба апостроф (\') зөвшөөрнө';

  @override
  String get onboarding_profile_title => 'Таныг хэн гэж дуудах вэ?';

  @override
  String get onboarding_profile_subtitle =>
      'Нийгэмлэгийн бусад гишүүд таныг ингэж харна';

  @override
  String get onboarding_profile_note =>
      'Та үүнийг хүссэн үедээ Тохиргоо хэсэгт өөрчилж болно.';

  @override
  String get onboarding_profile_display_name_required =>
      'Харагдах нэрээ оруулна уу';

  @override
  String get about_title => 'Тухай';

  @override
  String get about_connect_with_us => 'Бидэнтэй холбогдох...';

  @override
  String get about_description =>
      'Бид буддистуудад өдөр бүр суралцаж, дадлага хийж, бусадтай холбогдох замаар хор хөнөөлийг багасгаж, сайн үйлийг арвижуулж, өөрийн сэтгэлээ илүү сайн таньж мэдэхэд тусалдаг.';

  @override
  String get about_social_website => 'Вэбсайт';

  @override
  String get me_guest_headline => 'Бүрэн боломжийг нээ';

  @override
  String get me_guest_subtitle =>
      'Ахицаа хадгалахын тулд үнэгүй бүртгэл үүсгэнэ үү';

  @override
  String get me_my_stats => 'Миний статистик';

  @override
  String me_day_streak(int count) {
    return '$count өдрийн дараалал';
  }

  @override
  String me_best_streak(int count) {
    return 'Хамгийн урт дараалал: $count өдөр';
  }

  @override
  String get accumulations => 'Хуримтлал';

  @override
  String get accumulations_search => 'Хуримтлал хайх...';

  @override
  String get accumulations_search_for => 'Хуримтлал хайх';

  @override
  String get accumulations_no_found => 'Хуримтлал олдсонгүй';

  @override
  String get me_accumulation => 'Нийт хуримтлал';

  @override
  String get me_minutes => 'минут';

  @override
  String get me_hours => 'цаг';

  @override
  String get me_total_meditation_time => 'Нийт бясалгалын хугацаа';

  @override
  String get me_days_plan_practiced_suffix => 'нийт дуусгасан төлөвлөгөөт өдөр';

  @override
  String get me_streak_share_quote =>
      'WeBuddhist дээрх миний одоогийн дараалал!';

  @override
  String me_streak_days_count(int count) {
    return '$count өдөр';
  }

  @override
  String get share_this_streak => 'Дарааллаа хуваалцах';

  @override
  String get me_streak_share_error =>
      'Дарааллыг хуваалцах боломжгүй. Дахин оролдоно уу';

  @override
  String get delete_account_title => 'Бүртгэл устгах';

  @override
  String get delete_account_description =>
      'Хэрэв та бүртгэлээ устгавал WeBuddhist доторх таны бүх мэдээлэл, түүх, хувийн тохиргоо бүрмөсөн устгагдана. Энэ үйлдлийг буцаах боломжгүйг анхаарна уу. Үргэлжлүүлэхийн тулд доорх товчийг дарна уу.';

  @override
  String get delete_account_button => 'Бүртгэл устгах';

  @override
  String get delete_account_confirm_message =>
      'Та WeBuddhist бүртгэлээ устгахдаа итгэлтэй байна уу?';

  @override
  String get legal_title => 'Хууль эрх зүй';

  @override
  String get legal_terms_of_service => 'Үйлчилгээний нөхцөл';

  @override
  String get legal_privacy_policy => 'Нууцлалын бодлого';

  @override
  String get follow => 'Дагах';

  @override
  String get calendar_title => 'Хуанли';

  @override
  String get calendar_choose_calendar => 'Хуанли сонгох';

  @override
  String get settings_calendar_row => 'Calendar';

  @override
  String get calendar_tradition_vajrayana => 'Очир хөлгөн';

  @override
  String get calendar_tradition_theravada => 'Тэравада';

  @override
  String get calendar_tradition_mahayana => 'Их хөлгөн';

  @override
  String get calendar_type_phugpa => 'Төвөд (Пүгба)';

  @override
  String get calendar_type_tsurphu => 'Төвөд (Цурпү)';

  @override
  String get calendar_type_nyingmapa => 'Нингма';

  @override
  String get calendar_type_sinhalese => 'Синхала';

  @override
  String get calendar_type_thai => 'Тай';

  @override
  String get calendar_type_burmese => 'Бирм';

  @override
  String get calendar_type_mahanikaya => 'Маха Никая';

  @override
  String get calendar_type_myanmar => 'Мьянмар';

  @override
  String get calendar_type_lao => 'Лаос';

  @override
  String get calendar_type_chinese => 'Хятад';

  @override
  String get calendar_type_vietnamese => 'Вьетнам';

  @override
  String get calendar_type_korean => 'Солонгос';

  @override
  String get calendar_type_japanese => 'Япон';

  @override
  String get calendar_today => 'Өнөөдөр';

  @override
  String get calendar_no_events => 'Арга хэмжээ алга';

  @override
  String get calendar_source_lunar => 'Билгийн тоолол';

  @override
  String get calendar_add_event => 'Арга хэмжээ нэмэх';

  @override
  String get calendar_event_name => 'Арга хэмжээний нэр';

  @override
  String get calendar_event_name_hint => 'Хуанлидаа арга хэмжээ нэмэх';

  @override
  String get calendar_repeat => 'Давтах';

  @override
  String get calendar_does_not_repeat => 'Давтахгүй';

  @override
  String get calendar_repeat_weekly => 'Долоо хоног бүр';

  @override
  String get calendar_repeat_monthly => 'Сар бүр';

  @override
  String get calendar_repeat_yearly => 'Жил бүр';

  @override
  String calendar_repeat_monthly_lunar(String day) {
    return 'Сар бүр (билгийн $day-ний өдөр)';
  }

  @override
  String get calendar_repeat_yearly_lunar => 'Жил бүр (билгийн огноо)';

  @override
  String get calendar_delete_event => 'Арга хэмжээ устгах';

  @override
  String get calendar_delete_event_title => 'Арга хэмжээг устгах уу?';

  @override
  String calendar_delete_event_body(String title) {
    return '\"$title\" таны хуанлиас хасагдана. Үүнийг буцаах боломжгүй.';
  }

  @override
  String get calendar_delete_repeating_title =>
      'Давтагдах арга хэмжээг устгах уу?';

  @override
  String calendar_delete_repeating_body(String title, String repeat) {
    return '\"$title\" ($repeat)-ийн бүх огноо таны хуанлиас хасагдана. Үүнийг буцаах боломжгүй.';
  }

  @override
  String get calendar_event_deleted => 'Арга хэмжээ устгагдлаа';

  @override
  String get calendar_upcoming_events => 'Удахгүй болох арга хэмжээ';

  @override
  String get calendar_day_short => 'ӨДӨР';

  @override
  String get calendar_day_label => 'Өдөр';

  @override
  String calendar_lunar_month(String ordinal) {
    return '$ordinal билгийн сар';
  }

  @override
  String get moon_phase_new_moon => 'Шинэ сар';

  @override
  String get moon_phase_first_quarter => 'Тэргүүн улирал';

  @override
  String get moon_phase_full_moon => 'Тэргэл сар';

  @override
  String get join => 'Нэгдэх';

  @override
  String get group_member => 'гишүүн';

  @override
  String get group_members => 'гишүүд';

  @override
  String get group_tab_members => 'Гишүүд';

  @override
  String get group_tab_followers => 'Дагагчид';

  @override
  String group_members_heading(int count) {
    return 'Гишүүд ($count)';
  }

  @override
  String group_followers_heading(int count) {
    return 'Дагагчид($count)';
  }

  @override
  String get group_invite => 'Урих';

  @override
  String get group_notifications_title => 'Мэдэгдэл';

  @override
  String get group_notifications_chat => 'Орон зайн чат';

  @override
  String get group_notifications_content => 'Орон зайн агуулга';

  @override
  String get group_notifications_master_off =>
      'Аппын мэдэгдэл унтраалттай байна';

  @override
  String get group_notifications_open_settings => 'Асаах';

  @override
  String get group_notifications_update_failed =>
      'Мэдэгдлийн тохиргоог шинэчилж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_notifications_load_failed =>
      'Мэдэгдлийн тохиргоог ачаалж чадсангүй';

  @override
  String get group_chat_mute_notifications => 'Чатын мэдэгдлийг хаах';

  @override
  String get group_chat_unmute_notifications => 'Чатын мэдэгдлийг нээх';

  @override
  String get group_chat_notifications_muted => 'Чатын мэдэгдэл хаагдлаа';

  @override
  String get group_chat_notifications_unmuted => 'Чатын мэдэгдэл асаалттай';

  @override
  String get group_leave_confirm_message =>
      'Та энэ орон зайгаас зурвас, мэдээ авахаа болино';

  @override
  String get space_mala_name_label => 'Эрхийн нэр';

  @override
  String get space_mala_name_hint => 'ж.нь Оточ Манла';

  @override
  String get space_mala_mantra => 'Тарни';

  @override
  String get space_mala_script_label => 'Эх бичиг';

  @override
  String get space_mala_script_hint => 'ж.нь Төвд эсвэл Санскрит';

  @override
  String get space_mala_pronunciation_hint => 'Энэ хэлээр хэрхэн дуудагдах';

  @override
  String get space_mala_back_to_space => 'Орон зай руу буцах';

  @override
  String get space_malas_heading => 'Эрхи';

  @override
  String get space_mala_request_title => 'Эрх хүсэх';

  @override
  String get space_mala_request_row => 'Шинэ эрх хүсэх';

  @override
  String get space_mala_request_banner_title =>
      'Таны хүсэлт WeBuddhist багт очно';

  @override
  String get space_mala_request_banner_body =>
      'Бид хүсэлт бүрийг хянаж, эрхийг нэмнэ. Бэлэн болоход танд мэдэгдэл ирнэ.';

  @override
  String get space_mala_mantra_add_one =>
      'Эх бичиг шаардлагатай, дуудлага заавал биш';

  @override
  String get space_mala_pronunciation => 'Дуудлага';

  @override
  String get space_mala_beads_per_round => 'Нэг тойрогт ногдох сувд';

  @override
  String get space_mala_reference_image => 'Жишиг зураг (заавал биш)';

  @override
  String get space_mala_notes_label =>
      'Манай багт зориулсан тэмдэглэл (заавал биш)';

  @override
  String get space_mala_notes_hint =>
      'Уламжлал, багш, эх сурвалж эсвэл манай багийн мэдэх ёстой бусад зүйл';

  @override
  String get space_mala_send_request => 'Хүсэлт илгээх';

  @override
  String get space_mala_send_helper =>
      'Илгээхийн тулд нэр болон эх бичгийг нэмнэ үү';

  @override
  String get space_mala_request_discard_title => 'Энэ хүсэлтийг устгах уу?';

  @override
  String get space_mala_request_failed =>
      'Хүсэлт илгээж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_mala_request_forbidden =>
      'Зөвхөн орон зайн админ эрх хүсэх боломжтой.';

  @override
  String get space_mala_request_sent_title => 'Хүсэлт илгээгдлээ';

  @override
  String get space_mala_request_sent_body =>
      'Баярлалаа. Бид таны хүсэлтийг хянаж, эрхийг санд нэмнэ. Бэлэн болоход танд мэдэгдэл ирнэ.';

  @override
  String get space_mala_in_review => 'Хянагдаж байна';

  @override
  String space_mala_beads_sent_now(String count) {
    return '$count сувд · Дөнгөж сая илгээсэн';
  }

  @override
  String get group_leave_space => 'Орон зайнаас гарах';

  @override
  String get group_leave_space_confirm_title => 'Энэ орон зайнаас гарах уу?';

  @override
  String get group_leave_space_failed =>
      'Орон зайнаас гарч чадсангүй. Дахин оролдоно уу';

  @override
  String get group_request_to_join => 'Нэгдэх хүсэлт';

  @override
  String get group_request => 'Нэгдэх хүсэлт';

  @override
  String get group_request_sent => 'Хүсэлт илгээсэн';

  @override
  String get group_join_request_title => 'Нэгдэх хүсэлт';

  @override
  String get group_join_request_message_label => 'Зурвас (заавал биш)';

  @override
  String get group_join_request_message_hint =>
      'Та хэрхэн дадлага хийдэг вэ, эсвэл хэн таныг урьсан бэ?';

  @override
  String get group_join_request_send => 'Хүсэлт илгээх';

  @override
  String get group_join_request_sent_snackbar =>
      'Хүсэлт илгээгдлээ. Админ үүнийг хянана';

  @override
  String get group_join_request_error =>
      'Хүсэлт илгээх боломжгүй байна. Дахин оролдоно уу';

  @override
  String get group_join_requests_title => 'Нэгдэх хүсэлтүүд';

  @override
  String get group_join_requests_admit => 'Зөвшөөрөх';

  @override
  String get group_join_requests_deny => 'Татгалзах';

  @override
  String get group_join_requests_empty => 'Хүлээгдэж буй хүсэлт алга';

  @override
  String get group_join_requests_load_error =>
      'Нэгдэх хүсэлтүүдийг ачаалж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_join_requests_admit_error =>
      'Энэ хүсэлтийг зөвшөөрч чадсангүй. Дахин оролдоно уу';

  @override
  String get group_join_requests_deny_error =>
      'Энэ хүсэлтээс татгалзаж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_reports_title => 'Гомдол';

  @override
  String get group_reports_section_posts => 'Нийтлэлүүд';

  @override
  String get group_reports_section_comments => 'Сэтгэгдлүүд';

  @override
  String get group_reports_section_messages => 'Мессежүүд';

  @override
  String group_reports_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count гомдол',
    );
    return '$_temp0';
  }

  @override
  String get group_reports_view_post => 'Нийтлэл харах';

  @override
  String get group_reports_view_message => 'Мессеж харах';

  @override
  String get group_reports_delete_post => 'Нийтлэл устгах';

  @override
  String get group_reports_delete_comment => 'Сэтгэгдэл устгах';

  @override
  String get group_reports_delete_message => 'Мессеж устгах';

  @override
  String get group_reports_empty => 'Хянах гомдол алга';

  @override
  String get group_reports_load_error =>
      'Гомдлуудыг ачаалж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_reports_delete_confirm_title => 'Та итгэлтэй байна уу?';

  @override
  String get group_reports_delete_message_confirm =>
      'Энэ мессеж бүрмөсөн устгагдана';

  @override
  String get group_reports_message_removed => 'Мессежийг устгалаа';

  @override
  String get group_reports_delete_message_error =>
      'Мессежийг устгаж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_members_only_title => 'Зөвхөн гишүүдэд';

  @override
  String get group_members_only_message =>
      'Агуулгыг үзэхийн тулд энэ орон зайд нэгдээрэй';

  @override
  String get group_join_request_waiting_title => 'Админы хариуг хүлээж байна';

  @override
  String get group_join_request_waiting_message =>
      'Таны хүсэлтийг хянасны дараа бид танд мэдэгдэнэ';

  @override
  String get group_members_load_error =>
      'Гишүүдийг ачаалж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_followers_load_error =>
      'Дагагчдыг ачаалж чадсангүй. Дахин оролдоно уу.';

  @override
  String get group_members_empty => 'Одоогоор гишүүн байхгүй';

  @override
  String get group_member_admin => 'Админ';

  @override
  String get group_member_owner => 'Эзэмшигч';

  @override
  String group_remove_member(String name) {
    return '$name-г хасах';
  }

  @override
  String group_remove_member_title(String name) {
    return '$name-г хасах';
  }

  @override
  String group_remove_member_message(String duration) {
    return 'Түүнийг энэ орон зайгаас хасах бөгөөд $duration хугацаанд дахин нэгдэх боломжгүй.';
  }

  @override
  String get group_remove_member_blocked_for =>
      'Дахин нэгдэх боломжгүй хугацаа';

  @override
  String get group_remove_member_duration_day => '1 өдөр';

  @override
  String group_remove_member_duration_days(int count) {
    return '$count өдөр';
  }

  @override
  String get group_remove_member_duration_year => '1 жил';

  @override
  String get group_remove_member_reason_label => 'Шалтгаан (заавал биш)';

  @override
  String get group_remove_member_reason_hint =>
      'Та энэ гишүүнийг яагаад хасаж байна вэ?';

  @override
  String get group_remove_member_action => 'Гишүүнийг хасах';

  @override
  String group_remove_member_success(String name) {
    return '$name орон зайгаас хасагдлаа';
  }

  @override
  String get group_remove_member_error =>
      'Энэ гишүүнийг хасаж чадсангүй. Дахин оролдоно уу';

  @override
  String group_join_banned_until(String date) {
    return 'Та энэ орон зайгаас хасагдсан тул $date хүртэл дахин нэгдэх боломжгүй';
  }

  @override
  String get group_join_banned =>
      'Та энэ орон зайгаас хасагдсан тул одоогоор дахин нэгдэх боломжгүй';

  @override
  String get group_removed_title => 'Та энэ орон зайгаас хасагдсан байна';

  @override
  String group_removed_message(String group, String duration) {
    return '$group-ийн админ таныг энэ орон зайгаас хаслаа. Та $duration-ийн турш түүний нийтлэл, арга хэмжээ, дадлагыг үзэх эсвэл дахин нэгдэх хүсэлт гаргах боломжгүй.';
  }

  @override
  String group_removed_message_no_date(String group) {
    return '$group-ийн админ таныг энэ орон зайгаас хаслаа. Админ зөвшөөрөх хүртэл та дахин нэгдэх боломжгүй';
  }

  @override
  String get group_removed_rejoin_label =>
      'Та энэ орон зайд нэгдэх хүсэлтийг дараах өдөр гаргах боломжтой';

  @override
  String group_removed_rejoin_value(String date, String remaining) {
    return '$date · $remaining';
  }

  @override
  String get group_removed_day_left => '1 өдөр үлдсэн';

  @override
  String group_removed_days_left(int count) {
    return '$count өдөр үлдсэн';
  }

  @override
  String get group_removed_last_day => 'Нэг өдөр хүрэхгүй хугацаа үлдсэн';

  @override
  String get group_followers_empty => 'Одоогоор дагагч байхгүй';

  @override
  String get group_follower => 'дагагч';

  @override
  String get group_followers => 'дагагчид';

  @override
  String get group_links_title => 'Холбоосууд';

  @override
  String get group_about_description => 'Тайлбар';

  @override
  String get group_about_empty => 'Одоогоор мэдээлэл алга';

  @override
  String group_and_more_links(int count) {
    return 'болон дахиад $count холбоос';
  }

  @override
  String get group_practice_with_us => 'Бидэнтэй хамт дадлага хий';

  @override
  String series_practicing_with_group(String groupName) {
    return '$groupName-тай хамт дадлага хийж байна';
  }

  @override
  String get group_change_practice_title => 'Дадлагын орон зайг өөрчлөх';

  @override
  String get group_change_practice_message =>
      'Та энэ төлөвлөгөөг өөр орон зайтай хамт аль хэдийн дадлага хийж байна. Дадлагын орон зайгаа өөрчлөх үү?';

  @override
  String get group_join_to_contribute => 'Хувь нэмэр оруулахын тулд нэгдэх';

  @override
  String get group_accumulator_join_error =>
      'Хуримтлалд нэгдэх боломжгүй байна. Дахин оролдоно уу';

  @override
  String get group_accumulator_practice_unavailable =>
      'This practice can\'t be opened right now.';

  @override
  String get group_accumulator_join_before_practice =>
      'Дадлагадаа нэмэхээсээ өмнө энэ хуримтлалд нэгдээрэй';

  @override
  String group_accumulator_participants(int count) {
    return '$count оролцогч';
  }

  @override
  String get group_accumulator_leaderboard => 'Тэргүүлэгчдийн самбар';

  @override
  String get group_accumulator_everyone => 'Бүгд';

  @override
  String get group_accumulator_me => 'Би';

  @override
  String get group_accumulator_my_contributions => 'Миний хувь нэмэр';

  @override
  String get group_accumulator_recited => 'Уншлага';

  @override
  String get group_accumulator_total => 'Нийт';

  @override
  String get group_accumulator_contributions_empty =>
      'Хувь нэмрээ хянахын тулд энэ хуримтлалд нэгдэнэ үү';

  @override
  String get group_accumulator_leaderboard_empty => 'Одоогоор уншлага алга';

  @override
  String get group_accumulator_recite_now => 'Одоо уншина уу';

  @override
  String get group_accumulator_view_practice => 'View practice';

  @override
  String get group_accumulator_chant_again => 'Дахин унших';

  @override
  String get group_accumulator_finish_session => 'Хуралдааныг дуусгах';

  @override
  String get group_accumulator_completed_recitations =>
      'You completed recitations';

  @override
  String get group_accumulator_recite_again => 'Recite again';

  @override
  String get group_accumulator_finish_and_count => 'Finish and count';

  @override
  String get group_accumulator_finish_without_counting =>
      'Finish without counting';

  @override
  String group_accumulator_recitations_counted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recitations counted',
      one: '1 recitation counted',
    );
    return '$_temp0';
  }

  @override
  String group_accumulator_recitation_count_badge(int count) {
    return '×$count';
  }

  @override
  String get undo => 'Undo';

  @override
  String get group_accumulator_offline_recitation => 'Офлайн уншлага';

  @override
  String get group_accumulator_add_offline_chants_title =>
      'Офлайн уншлага нэмэх:';

  @override
  String get group_accumulator_add_offline_chants_message =>
      'Энэ аппаас гадуур хийсэн уншлагынхаа тоог нэмнэ үү';

  @override
  String get group_accumulator_session_complete => 'Хуралдаан дууслаа!';

  @override
  String group_accumulator_session_recitations(int count) {
    return 'Та энэ хуралдаанд $count уншлага гүйцэтгэлээ';
  }

  @override
  String group_accumulator_session_share_message(
    int count,
    String accumulation,
    String group,
  ) {
    return 'Би WeBuddhist дээрх $group орон зайн \"$accumulation\" хуримтлалд $count уншлага гүйцэтгэлээ. Та ч бас надтай нэгдээрэй!';
  }

  @override
  String group_accumulator_session_share_message_no_group(
    int count,
    String accumulation,
  ) {
    return 'Би WeBuddhist дээр \"$accumulation\" хуримтлалд $count уншлага гүйцэтгэлээ. Та ч бас надтай нэгдээрэй!';
  }

  @override
  String get group_accumulator_session_share_error =>
      'Хуралдааныг хуваалцаж чадсангүй. Дахин оролдоно уу';

  @override
  String group_recitation_collection_share_message(
    String collection,
    String group,
  ) {
    return 'WeBuddhist дээрх $group-ийн \"$collection\" магтаалын номыг үзээрэй. Бидэнтэй хамт дадлага хийцгээе!';
  }

  @override
  String group_recitation_collection_share_message_no_group(String collection) {
    return 'WeBuddhist дээрх \"$collection\" магтаалын номыг үзээрэй. Бидэнтэй хамт дадлага хийцгээе!';
  }

  @override
  String group_recitation_collection_completed_title(String collection) {
    return '$collection completed';
  }

  @override
  String get group_recitation_collection_dedication =>
      'By this merit, may all beings\nbe free from suffering';

  @override
  String get share_this_verse => 'Энэ шүлгийг хуваалцах';

  @override
  String get shared_from => 'Хуваалцсан:';

  @override
  String get verse_share_error =>
      'Ишлэлийг хуваалцах боломжгүй. Дахин оролдоно уу';

  @override
  String verse_comments_title(int count) {
    return 'Comments · $count';
  }

  @override
  String verse_likes_title(int count) {
    return 'Likes · $count';
  }

  @override
  String get likes_title => 'Likes';

  @override
  String get likes_empty => 'No likes yet';

  @override
  String get verse_like_failed => 'Unable to update like. Please try again';

  @override
  String get verse_comment_failed => 'Unable to post comment. Please try again';

  @override
  String verse_comment_replying_to(String name) {
    return 'Replying to $name';
  }

  @override
  String get share_app_message =>
      'Би өдөр тутмын Буддын дадлага хийхийн тулд энэ аппыг ашиглаж байна, та ч дуртай болно гэж бодлоо.';

  @override
  String get share_streak_message =>
      'Би өдөр тутмын дадлагын зуршил хэлбэрийг бүрдүүлж байгаа бөгөөд үүнийгээ танд хуваалцахыг хүссэн. Найзтайгаа хамт хэвшлээ хадгалахад илүү хялбар байдаг. WeBuddhist дээр надтай нэгдээрэй.';

  @override
  String get share_chant_message =>
      'Би энэ дуулалыг тантай хуваалцахыг хүссэн. Та үүнийг дадлагажуулж, WeBuddhist дээр бусад дуулал болон судруудын бүтэн номын санг олж болно.';

  @override
  String get share_quote_message =>
      'Надад WeBuddhist дээрх энэ ишлэл таалагдсан тул тантай хуваалцахыг хүссэн. WeBuddhist аппликейшн дээр ийм мэдлэгтэй ишлэлүүдийг уншаарай.';

  @override
  String get share_poem_message =>
      'Надад WeBuddhist дээрх энэ шүлэг таалагдсан тул тантай хуваалцахыг хүссэн.';

  @override
  String share_poem_title(String title) {
    return '“$title”';
  }

  @override
  String get share_mala_message =>
      'Би WeBuddhist дээрх энэ тоолуурыг ашиглаж байгаа бөгөөд тантай хуваалцахыг хүссэн. Хаана ч байсан дадлагажуулахад хялбар арга юм.';

  @override
  String get share_passage_message =>
      'Надад энэ хэсэг таалагдсан тул тантай хуваалцахыг хүссэн. WeBuddhist дээр бүтэн ишлэлийг уншиж болно.';

  @override
  String get share_timer_message =>
      'Би WeBuddhist дээрх энэ бясалгалын таймерыг тантай хуваалцахыг хүссэн. Бясалгалын дадлага хийхэд хялбар болгодог.';

  @override
  String get share_plan_message =>
      'Би энэ Буддын дадлагын төлөвлөгөөг дагаж байгаа бөгөөд тантай хуваалцахыг хүссэн. WeBuddhist дээр надтай үнэгүй нэгдэж болно.';

  @override
  String get share_plan_subject => 'WeBuddhist дээр надтай нэгдээрэй';

  @override
  String get share_group_invite_message =>
      'Энэ орон зайд надтай нэгдээрэй. WeBuddhist дээр хамтдаа дадлага хийцгээе!';

  @override
  String get weekday_monday => 'Дав';

  @override
  String get weekday_tuesday => 'Мяг';

  @override
  String get weekday_wednesday => 'Лха';

  @override
  String get weekday_thursday => 'Пүр';

  @override
  String get weekday_friday => 'Баа';

  @override
  String get weekday_saturday => 'Бям';

  @override
  String get weekday_sunday => 'Ням';

  @override
  String get reader_search_failed =>
      'Хайлт амжилтгүй боллоо.\nДахин оролдоно уу';

  @override
  String get reader_swipe_up_for_more =>
      'Илүү ихийг үзэхийн тулд дээш шудрана уу';

  @override
  String get reader_videos => 'Бичлэгүүд';

  @override
  String get mala_no_mantras => 'Тарни алга байна';

  @override
  String get mala_count_load_error => 'Таны тоог ачаалж чадсангүй';

  @override
  String get bookmarks_empty_all_title => 'Хараахан хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_all_subtitle =>
      'Энд хадгалахын тулд юуг ч хавчуургалаарай';

  @override
  String get bookmarks_empty_plans_title =>
      'Хараахан төлөвлөгөө хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_plans_subtitle =>
      'Энд хадгалахын тулд төлөвлөгөө хавчуургалаарай';

  @override
  String get bookmarks_empty_malas_title =>
      'Хараахан эрх хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_malas_subtitle =>
      'Энд хадгалахын тулд эрх хавчуургалаарай';

  @override
  String get bookmarks_empty_group_accumulations_title =>
      'Хараахан орон зайн хуримтлал хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_group_accumulations_subtitle =>
      'Энд хадгалахын тулд хуримтлал хавчуургалаарай';

  @override
  String get bookmarks_empty_timers_title =>
      'Хараахан цаг хэмжигч хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_timers_subtitle =>
      'Энд хадгалахын тулд цаг хэмжигч хавчуургалаарай';

  @override
  String get bookmarks_empty_texts_title =>
      'Хараахан бичвэр хавчуургалаагүй байна';

  @override
  String get bookmarks_empty_texts_subtitle =>
      'Энд хадгалахын тулд бичвэр хавчуургалаарай';

  @override
  String get bookmark_removed => 'Хавчуургыг устгалаа';

  @override
  String get bookmark_remove_failed => 'Хавчуургыг устгаж чадсангүй';

  @override
  String get bookmark_saved => 'Хавчуургыг хадгаллаа';

  @override
  String get bookmark_save_failed => 'Хавчуургыг хадгалж чадсангүй';

  @override
  String get bookmarks_yesterday => 'Өчигдөр';

  @override
  String get webview_timeout_error =>
      'Хуудас ачаалахад хэт удлаа. Интернэт холболтоо шалгана уу';

  @override
  String get webview_load_failed => 'Хуудсыг ачаалж чадсангүй';

  @override
  String get privacy_policy_load_error =>
      'Нууцлалын бодлогын хуудсыг ачаалж чадсангүй';

  @override
  String get terms_of_service_load_error =>
      'Үйлчилгээний нөхцлийн хуудсыг ачаалж чадсангүй';

  @override
  String get series_enroll_error => 'Цувралд бүртгүүлж чадсангүй';

  @override
  String series_share_message(String title, String url) {
    return 'WeBuddhist дээр $title-г надтай хамт дадлагажаарай.\n\n$url';
  }

  @override
  String get player_back_10 => '10 секунд ухраах';

  @override
  String get player_pause => 'Түр зогсоох';

  @override
  String get player_play => 'Тоглуулах';

  @override
  String get player_forward_10 => '10 секунд урагшлуулах';

  @override
  String get player_fullscreen => 'Бүтэн дэлгэц';

  @override
  String get player_exit_fullscreen => 'Бүтэн дэлгэцээс гарах';

  @override
  String get session_plans_load_error =>
      'Төлөвлөгөөг ачаалж чадсангүй.\nДараа дахин оролдоно уу';

  @override
  String get session_chants_load_error => 'Уншлагыг ачаалж чадсангүй';

  @override
  String get session_no_chants => 'Уншлага олдсонгүй';

  @override
  String get session_malas_load_error => 'Малаг ачаалж чадсангүй';

  @override
  String get session_no_malas => 'Мала олдсонгүй';

  @override
  String get session_timers_load_error => 'Цаг хэмжигчийг ачаалж чадсангүй';

  @override
  String get session_no_timers => 'Цаг хэмжигч олдсонгүй';

  @override
  String days_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count өдөр',
      one: '1 өдөр',
    );
    return '$_temp0';
  }

  @override
  String timer_minute_session(int minutes) {
    return '$minutes минутын дасгал';
  }

  @override
  String get timer_notification_in_progress => 'Бясалгал үргэлжилж байна';

  @override
  String timer_notification_paused(String time) {
    return 'Түр зогссон · $time үлдсэн';
  }

  @override
  String get timer_notification_complete => 'Таны хуралдаан дууслаа';

  @override
  String plan_day_of(int day, int total) {
    return '$total өдрийн $day-р өдөр';
  }

  @override
  String pagination_position(int current, int total) {
    return '$total-аас $current';
  }

  @override
  String get plan_shorts_title => 'Хамт олны богино бичлэгүүд';

  @override
  String get author_details_load_error =>
      'Зохиогчийн мэдээллийг ачаалж чадсангүй.\nДахин оролдоно уу';

  @override
  String get link_cannot_open => 'Энэ холбоосыг нээж чадсангүй';

  @override
  String get link_invalid => 'Буруу URL';

  @override
  String get author_no_plans => 'Одоогоор төлөвлөгөө үүсгээгүй байна';

  @override
  String get author_plans_load_error => 'Төлөвлөгөөг ачаалж чадсангүй';

  @override
  String get drag_to_resize => 'Хэмжээг өөрчлөхийн тулд чирнэ үү';

  @override
  String get day_completion_share_message =>
      'Би WeBuddhist дээр өөрийн дадлагын нэг өдрийг дуусгалаа. Надтай нэгдэж, хамтдаа өдөр тутмын дадлагын зуршил бий болгоцгооё.';

  @override
  String group_accumulator_share_message(String accumulation, String group) {
    return 'Би WeBuddhist дээрх $group орон зайн \"$accumulation\" хуримтлалд оролцож байна. Та ч бас надтай нэгдээрэй!';
  }

  @override
  String group_accumulator_share_message_no_group(String accumulation) {
    return 'Би WeBuddhist дээр \"$accumulation\" хуримтлалд оролцож байна. Та ч бас надтай нэгдээрэй!';
  }

  @override
  String get chats_title => 'Чатууд';

  @override
  String get chats_empty_title => 'Одоогоор чат алга';

  @override
  String get chats_empty_body => 'Чатлаж эхлэхийн тулд орон зайд нэгдээрэй';

  @override
  String get group_chat_inappropriate =>
      'Энэ зурвас зөвшөөрөгдөөгүй үг хэллэг агуулсан тул илгээгдсэнгүй';

  @override
  String get group_chat_not_a_member =>
      'Зөвхөн гишүүд энэ чатыг нээх боломжтой';

  @override
  String get group_chat_open => 'Чат';

  @override
  String get group_chat_message_hint => 'Зурвас';

  @override
  String get group_chat_today => 'Өнөөдөр';

  @override
  String get group_chat_yesterday => 'Өчигдөр';

  @override
  String get group_chat_empty_title => 'Одоогоор зурвас алга';

  @override
  String get group_chat_empty_body => 'Орон зайтайгаа яриа эхлүүлээрэй';

  @override
  String get group_chat_load_failed => 'Зурвасуудыг ачаалж чадсангүй';

  @override
  String get chat_room_closed => 'This chat has been closed.';

  @override
  String get group_chat_message_not_found => 'Энэ зурвас чатад байхгүй болсон';

  @override
  String get group_chat_message_too_far_back =>
      'This message is further back in the chat';

  @override
  String get group_chat_keep_looking => 'Keep looking';

  @override
  String get group_chat_retry => 'Дахин оролдох';

  @override
  String get group_chat_unknown_sender => 'Гишүүн';

  @override
  String get group_chat_reactions_all => 'Бүгд';

  @override
  String get group_chat_reacted => 'Хариу үйлдэл үзүүлсэн';

  @override
  String get group_chat_reply => 'Хариулах';

  @override
  String get group_chat_copy => 'Хуулах';

  @override
  String get group_chat_copied => 'Зурвас хуулагдлаа';

  @override
  String get group_chat_report => 'Мэдээлэх';

  @override
  String get group_chat_report_title => 'Та яагаад үүнийг мэдээлж байна вэ?';

  @override
  String get group_chat_report_privacy => 'Таны нэр нууц хэвээр үлдэнэ';

  @override
  String get group_chat_report_reason_harassment => 'Дарамт эсвэл доромжлол';

  @override
  String get group_chat_report_reason_hate =>
      'Үзэн ядалт эсвэл хор хөнөөлтэй үг';

  @override
  String get group_chat_report_reason_sexual => 'Бэлгийн эсвэл илэрхий агуулга';

  @override
  String get group_chat_report_reason_spam => 'Спам эсвэл луйвар';

  @override
  String get group_chat_report_reason_off_topic =>
      'Сэдвээс гадуур эсвэл саад учруулсан';

  @override
  String get group_chat_report_reason_other => 'Бусад';

  @override
  String get group_chat_report_note_title => 'Тэмдэглэл нэмэх';

  @override
  String get group_chat_report_note_hint => 'Бусад...';

  @override
  String get group_chat_report_submit => 'Мэдээлэл илгээх';

  @override
  String get group_chat_report_thanks => 'Санал хүсэлтэд баярлалаа';

  @override
  String get group_chat_report_offline =>
      'Та офлайн байна. Дараа дахин оролдоно уу';

  @override
  String get group_chat_report_failed => 'Мэдээллийг илгээж чадсангүй';

  @override
  String get group_chat_report_retry => 'Дахин оролдох';

  @override
  String get group_chat_delete => 'Устгах';

  @override
  String get group_chat_delete_title => 'Зурвасыг устгах уу?';

  @override
  String group_chat_delete_title_many(int count) {
    return '$count зурвасыг устгах уу?';
  }

  @override
  String group_chat_delete_confirm_body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Эдгээр зурвас бүх хүний хувьд чатаас устгагдана',
      one: 'Энэ зурвас бүх хүний хувьд чатаас устгагдана',
    );
    return '$_temp0';
  }

  @override
  String group_chat_delete_failed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count зурвасыг устгаж чадсангүй',
      one: 'Зурвасыг устгаж чадсангүй',
    );
    return '$_temp0';
  }

  @override
  String group_chat_selection_limit(int count) {
    return 'Та $count хүртэл зурвас сонгох боломжтой';
  }

  @override
  String get group_chat_message_deleted_by_sender => 'Энэ зурвас устгагдсан';

  @override
  String get group_chat_reaction_failed =>
      'Таны хариу үйлдлийг хадгалж чадсангүй';

  @override
  String group_chat_reactions_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хариу үйлдэл',
      one: '1 хариу үйлдэл',
    );
    return '$_temp0';
  }

  @override
  String get group_chat_you => 'Та';

  @override
  String get group_chat_tap_to_remove => 'Арилгахын тулд дарна уу';

  @override
  String get group_chat_reply_parent_gone =>
      'Тэр зурвас байхгүй болсон тул ишлэлийг хаслаа. Зурвасаа нийтлэхийн тулд дахин илгээнэ үү';

  @override
  String get group_chat_preview_photo => 'Photo';

  @override
  String group_chat_preview_photos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get group_chat_preview_video => 'Video';

  @override
  String group_chat_preview_videos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String get group_chat_preview_media => 'Media';

  @override
  String get group_chat_media_upload_failed =>
      'Couldn\'t upload media. Try again';

  @override
  String group_chat_media_sending(int current, int total) {
    return 'Sending $current of $total';
  }

  @override
  String get group_chat_media_failed => 'Failed';

  @override
  String get group_chat_media_share_title => 'Share in chat';

  @override
  String get group_chat_media_gallery => 'Gallery';

  @override
  String get group_chat_media_camera => 'Camera';

  @override
  String get group_chat_media_photo => 'Photo';

  @override
  String get group_chat_media_video => 'Video';

  @override
  String get group_chat_media_caption_hint => 'Message…';

  @override
  String get group_chat_media_camera_caption_hint => 'Add a caption…';

  @override
  String get group_chat_media_send => 'Send';

  @override
  String get group_chat_media_limited_access =>
      'Only the photos you allowed are shown.';

  @override
  String get group_chat_media_select_more => 'Select more';

  @override
  String get group_chat_media_permission_title => 'Allow photo access';

  @override
  String get group_chat_media_permission_body =>
      'Allow access to your photos in Settings to share photos and videos.';

  @override
  String get group_chat_media_open_settings => 'Open Settings';

  @override
  String get group_chat_media_empty =>
      'No photos or videos found on this device.';

  @override
  String get group_chat_media_empty_limited =>
      'None of the photos you allowed are here yet.';

  @override
  String get group_chat_media_unreadable =>
      'Some items couldn’t be loaded and were deselected. Select them again or send the rest.';

  @override
  String group_chat_media_photo_limit(int count) {
    return 'You can select up to $count photos.';
  }

  @override
  String group_chat_media_mixed_selection(int count) {
    return 'Send up to $count photos, or one video on its own.';
  }

  @override
  String get group_chat_media_video_unreadable =>
      'This video can’t be opened. Pick another one.';

  @override
  String get group_chat_media_error_photo_too_large =>
      'This photo is too large to send, even after compressing it.';

  @override
  String get group_chat_media_error_too_large =>
      'This file is too large to send.';

  @override
  String group_chat_media_error_too_long(String max) {
    return 'Videos can be up to $max.';
  }

  @override
  String get group_chat_media_error_unsupported =>
      'This file type can’t be sent.';

  @override
  String get group_chat_media_error_rate_limited =>
      'You’ve shared a lot of photos and videos. Try again later.';

  @override
  String get group_chat_media_error_disabled =>
      'Photos and videos are turned off in this chat.';

  @override
  String get group_chat_media_video_busy =>
      'Another video is still being prepared. Try again in a moment.';

  @override
  String group_chat_media_video_too_large(String size, int max) {
    return 'This video is $size MB. Videos can be up to $max MB, so it can’t be added.';
  }

  @override
  String group_chat_media_video_too_long(String duration, String max) {
    return 'This video is $duration. Videos can be up to $max, so it can’t be added.';
  }

  @override
  String group_chat_media_camera_too_large(String size, int max) {
    return 'This video is $size MB. Videos can be up to $max MB. Record a shorter clip.';
  }

  @override
  String group_chat_media_camera_too_long(String duration, String max) {
    return 'This video is $duration. Videos can be up to $max. Record a shorter clip.';
  }

  @override
  String group_chat_media_position(int index, int total) {
    return '$index of $total';
  }

  @override
  String get group_chat_media_download => 'Download';

  @override
  String get group_chat_media_saved => 'Saved to your photos';

  @override
  String get group_chat_media_save_failed => 'Couldn\'t save. Try again';

  @override
  String get group_chat_media_save_denied =>
      'Allow photo access in Settings to save';

  @override
  String get group_chat_media_mute => 'Mute';

  @override
  String get group_chat_media_unmute => 'Unmute';

  @override
  String get group_chat_browser_open_external => 'Open in browser';

  @override
  String get group_chat_browser_copy_link => 'Copy link';

  @override
  String get group_chat_browser_link_copied => 'Link copied';

  @override
  String get group_chat_browser_back => 'Back';

  @override
  String get group_chat_browser_forward => 'Forward';

  @override
  String get group_chat_browser_load_failed => 'This page couldn\'t be loaded';

  @override
  String get group_tab_posts => 'Нийтлэл';

  @override
  String get group_tab_events => 'Арга хэмжээ';

  @override
  String get group_tab_learn => 'Learn';

  @override
  String get group_learn_empty_title => 'No reels yet';

  @override
  String get group_learn_empty_message =>
      'Short videos and carousels this space publishes appear here';

  @override
  String get group_learn_load_error => 'Unable to load reels. Please try again';

  @override
  String get group_learn_reel => 'Reel';

  @override
  String group_learn_views(String count) {
    return '$count views';
  }

  @override
  String get learn_just_watched => 'Just watched';

  @override
  String get group_posts_empty_title => 'Одоогоор нийтлэл алга';

  @override
  String get group_posts_empty_message =>
      'Орон зайныхаа анхны мэдээг хуваалцаарай';

  @override
  String get group_posts_load_error =>
      'Нийтлэлүүдийг ачаалж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_post_button => 'Нийтлэх';

  @override
  String get group_post_new_title => 'Шинэ нийтлэл';

  @override
  String get group_post_posting_to => 'Нийтлэх газар:';

  @override
  String get group_post_caption_hint => 'Шинэ юу байна?';

  @override
  String get group_post_photos => 'Зураг';

  @override
  String get group_post_link => 'Холбоос';

  @override
  String get group_post_discard_title => 'Нийтлэлийг цуцлах уу?';

  @override
  String get group_post_discard_message => 'Таны бичсэн зүйл устах болно';

  @override
  String get group_post_keep_editing => 'Үргэлжлүүлэн засах';

  @override
  String get group_post_discard => 'Цуцлах';

  @override
  String get group_post_add_link_title => 'Холбоос нэмэх';

  @override
  String get group_post_add_link_hint =>
      'Холбоос буулгавал бид урьдчилан харуулна';

  @override
  String get group_post_link_field_hint => 'Холбоос';

  @override
  String get group_post_attach => 'Хавсаргах';

  @override
  String get group_post_attach_as_link => 'Холбоос болгон хавсаргах';

  @override
  String get group_post_preview_failed_title =>
      'Урьдчилан харагдацыг ачаалж чадсангүй';

  @override
  String get group_post_preview_failed_message =>
      'Та үүнийг холбоос болгон хавсаргаж болно';

  @override
  String get group_post_invalid_link =>
      'Зөв холбоос оруулна уу, жишээ нь: https://example.com';

  @override
  String get group_post_in_app_content => 'In-app content';

  @override
  String get group_post_add_in_app_content_title => 'Add in-app content';

  @override
  String get group_post_in_app_content_empty => 'Nothing to add yet';

  @override
  String group_post_photo_limit(int count) {
    return 'Та $count хүртэл зураг нэмэх боломжтой';
  }

  @override
  String get group_post_upload_error =>
      'Зургуудыг байршуулж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_post_publish_error =>
      'Таны нийтлэлийг нийтэлж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_post_published => 'Таны нийтлэл нийтлэгдлээ.';

  @override
  String get group_post_delete_title => 'Нийтлэлийг устгах уу?';

  @override
  String get group_post_delete_message => 'Энэ нийтлэл бүрмөсөн устгагдана';

  @override
  String get group_post_delete_failed =>
      'Нийтлэлийг устгаж чадсангүй. Дахин оролдоно уу';

  @override
  String get edit => 'Засах';

  @override
  String get group_post_edit_title => 'Нийтлэл засах';

  @override
  String get group_post_update_error =>
      'Таны өөрчлөлтийг хадгалж чадсангүй. Дахин оролдоно уу';

  @override
  String get group_post_updated => 'Таны өөрчлөлт хадгалагдлаа';

  @override
  String get chant_book_already_in_practices =>
      'Энэ магтаалын ном таны дадлагад аль хэдийн байна';

  @override
  String get practice_group_accumulator_already_added =>
      'Энэ хуримтлал таны дадлагад аль хэдийн байна';

  @override
  String get event_live_badge => 'ШУУД';

  @override
  String get event_live_video_mode => 'Бичлэг';

  @override
  String get event_live_audio_mode => 'Аудио';

  @override
  String get event_live_go_live => 'Шууд';

  @override
  String get event_replays => 'Дахин үзэх';

  @override
  String event_replay_session(String day, String session) {
    return '$day-р өдөр · $session-р хэсэг';
  }

  @override
  String get event_replay_recording => 'Бичлэг';

  @override
  String get event_replay_back_to_live => 'Шууд руу буцах';

  @override
  String get event_replays_empty => 'Бичлэг хараахан алга';

  @override
  String get event_puja_starts_in => 'Пүжа эхлэхэд';

  @override
  String get event_puja_not_started => 'Пүжа хараахан эхлээгүй байна';

  @override
  String get event_prayer_requests => 'Залбирлын хүсэлтүүд';

  @override
  String event_prayer_request_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      one: '1 хүсэлт',
      other: '$count хүсэлт',
    );
    return '$_temp0';
  }

  @override
  String get event_prayer_empty_title => 'Одоогоор залбирлын хүсэлт алга';

  @override
  String get event_prayer_empty_body =>
      'Таны болон таны орон зайн хүсэлтүүд энд харагдана';

  @override
  String get event_prayer_add => 'Залбирлын хүсэлт нэмэх';

  @override
  String get event_prayer_hint => 'Залбирлын хүсэлтээ хуваалцаарай';

  @override
  String event_prayer_hint_intention(String topics) {
    return 'Request a prayer for: $topics';
  }

  @override
  String get event_prayer_load_failed =>
      'Залбирлын хүсэлтүүдийг ачаалж чадсангүй';

  @override
  String get event_prayer_closed =>
      'Энэ арга хэмжээний залбирлын хүсэлт хаагдсан';

  @override
  String get group_prayer_closed => 'Prayer requests are closed for this space';

  @override
  String get group_prayer_delete_body =>
      'It will be removed for everyone in this space.';

  @override
  String get event_prayer_pray => 'Залбирах';

  @override
  String event_prayer_my_count(int count) {
    return '+$count';
  }

  @override
  String get event_prayer_new_request => 'Шинэ залбирлын хүсэлт';

  @override
  String get event_prayer_edit_request => 'Edit prayer request';

  @override
  String get event_prayer_delete_title => 'Delete prayer request?';

  @override
  String get event_prayer_delete_body =>
      'It will be removed for everyone in this event.';

  @override
  String get event_prayer_delete_failed =>
      'The prayer request couldn\'t be deleted';

  @override
  String get event_prayer_choose_intention => 'Залбирлын зорилго сонгох';

  @override
  String get event_prayer_intentions_failed =>
      'Залбирлын зорилгуудыг ачаалж чадсангүй';

  @override
  String get event_prayer_request_button => 'Залбирал хүсэх';

  @override
  String get event_prayer_you => 'Та';

  @override
  String get event_prayer_waiting_first => 'Эхний залбирлыг хүлээж байна...';

  @override
  String event_prayer_more_praying(int count) {
    return '+$count хүн нэмж залбирсан';
  }

  @override
  String event_prayer_people_praying(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хүн залбирсан',
      one: '$count хүн залбирсан',
    );
    return '$_temp0';
  }

  @override
  String get event_prayer_praying_for_you => 'Таны төлөө залбирсан';

  @override
  String get event_prayer_your_request => 'Таны хүсэлт';

  @override
  String get event_prayer_supporters_failed =>
      'Хэн залбирч байгааг ачаалж чадсангүй.';

  @override
  String get event_prayer_no_supporters => 'Одоогоор хэн ч залбираагүй байна';

  @override
  String get event_prayer_sort_by => 'Pray for';

  @override
  String get event_prayer_sort_needs_prayers => 'Needs prayers';

  @override
  String get event_prayer_sort_most_prayed => 'Most prayed';

  @override
  String get event_prayer_sort_newest => 'Newest';

  @override
  String get event_prayer_sort_oldest => 'Oldest';

  @override
  String get event_prayer_sort_by_intention => 'By intention';

  @override
  String get event_prayer_clear_intention => 'Clear intention';

  @override
  String get event_prayer_filter_empty_title => 'No requests match';

  @override
  String get event_prayer_filter_empty_body => 'Try another sort or intention';

  @override
  String get event_prayer_see_translation => 'See translation';

  @override
  String get event_prayer_see_original => 'See original';

  @override
  String event_prayer_translated_from(String language) {
    return 'Translated from $language';
  }

  @override
  String get event_prayer_translated => 'Translated';

  @override
  String get event_prayer_sort_mine => 'My prayers';

  @override
  String get event_prayer_section_active => 'Active';

  @override
  String get event_prayer_section_accomplished => 'Accomplished';

  @override
  String get event_prayer_mark_accomplished => 'Accomplished';

  @override
  String get event_prayer_mark_active => 'Mark as active';

  @override
  String get event_prayer_mine_empty_title => 'No prayer requests from you yet';

  @override
  String get event_prayer_mine_empty_body =>
      'Requests you post here will appear in this list';

  @override
  String get event_prayer_update_failed =>
      'The prayer request couldn\'t be updated';

  @override
  String get event_prayer_find => 'Find a prayer for you';

  @override
  String get event_prayer_random => 'Random';

  @override
  String get event_prayer_finding => 'Finding a blessing request...';

  @override
  String get event_prayer_found => 'This person needs your prayer';

  @override
  String get event_prayer_skip => 'Skip';

  @override
  String get event_prayer_next => 'Next prayer request';

  @override
  String get event_prayer_be_first => 'Be the first to pray';

  @override
  String get event_prayer_random_empty_title => 'No prayers to find yet';

  @override
  String get event_prayer_random_empty_body =>
      'No one else has posted a request here yet';

  @override
  String get event_prayer_random_failed => 'Couldn\'t find a prayer';

  @override
  String event_prayer_people_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String event_prayer_prayers_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prayers',
      one: '1 prayer',
    );
    return '$_temp0';
  }

  @override
  String get me_prayer_requests => 'My prayer requests';

  @override
  String get me_prayer_requests_empty_title => 'No prayer requests yet';

  @override
  String get me_prayer_requests_empty_body =>
      'Requests you post in spaces and events will appear here';

  @override
  String get me_prayer_delete_body =>
      'It will be removed for everyone in that space or event.';

  @override
  String get recitation_live_sync => 'Синк хийх';

  @override
  String get recitation_live_label => 'Шууд';

  @override
  String get recitation_live_session_ended => 'Шууд хичээл дууссан';

  @override
  String get feedback_add_image => 'Зураг нэмэх';

  @override
  String feedback_image_limit(int count) {
    return 'Та $count хүртэл зураг хавсаргах боломжтой';
  }

  @override
  String get feedback_send => 'Илгээх';

  @override
  String get feedback_error_offline =>
      'Та офлайн байна. Дараа дахин оролдоно уу';

  @override
  String get feedback_error_rate_limited =>
      'Хэт олон хүсэлт илгээлээ. Түр хүлээгээд дахин оролдоно уу';

  @override
  String get feedback_error_too_large =>
      'Зургууд хэт том байна. Нэгийг хасаад дахин оролдоно уу';

  @override
  String get feedback_error_failed =>
      'Санал хүсэлтийг илгээж чадсангүй. Дахин оролдоно уу';

  @override
  String get feedback_error_unavailable =>
      'Санал хүсэлт одоогоор боломжгүй байна';

  @override
  String get settings_help_contact_row => 'Тусламж ба холбоо';

  @override
  String get help_contact_title => 'Тусламж ба холбоо';

  @override
  String get help_contact_intro =>
      'Асуудал мэдээлэх, санаа хуваалцах, эсвэл туслах, хамтран ажиллах санал тавина уу. Бид мессеж бүрийг уншдаг.';

  @override
  String get help_contact_message => 'Мессеж';

  @override
  String get help_contact_photos => 'Зураг эсвэл дэлгэцийн агшин (заавал биш)';

  @override
  String get help_contact_topic => 'Энэ юуны тухай вэ? (заавал биш)';

  @override
  String get help_contact_hint_default =>
      'Та бидэнд юу хэлэхийг хүсэж байна вэ?';

  @override
  String get help_contact_hint_report_problem =>
      'Юу болсон бэ, тэрний өмнөхөн та юу хийж байсан бэ? Дэлгэцийн агшин тус болно.';

  @override
  String get help_contact_hint_idea_feedback =>
      'WeBuddhist-ийг таны дадлагад илүү тустай болгоход юу хэрэгтэй вэ?';

  @override
  String get help_contact_hint_suggest_content =>
      'Та энд ямар сургаал, судар, багшийг үзэхийг хүсэж байна вэ? Холбоос оруулж болно.';

  @override
  String get help_contact_hint_help_collaborate =>
      'Та хэрхэн туслахыг хүсэж байна вэ? Ур чадвар, хэл, эсвэл зориулж болох цагаа хуваалцаарай.';

  @override
  String get help_topic_report_problem => 'Асуудал мэдээлэх';

  @override
  String get help_topic_idea_feedback => 'Санаа эсвэл санал';

  @override
  String get help_topic_suggest_content => 'Агуулга санал болгох';

  @override
  String get help_topic_help_collaborate => 'Туслах эсвэл хамтрах';

  @override
  String get help_contact_footer =>
      'Хариулт таны Чатууд хэсэгт WeBuddhist багаас ирнэ.';

  @override
  String get help_contact_sent_title => 'Мессеж илгээгдлээ';

  @override
  String get help_contact_sent_body =>
      'Баярлалаа. Бид ихэвчлэн 1 өдрийн дотор хариулдаг. Хариултыг Чатууд хэсгээс WeBuddhist багаас олох болно.';

  @override
  String help_contact_sent_body_named(String name) {
    return 'Баярлалаа, $name. Бид ихэвчлэн 1 өдрийн дотор хариулдаг. Хариултыг Чатууд хэсгээс WeBuddhist багаас олох болно.';
  }

  @override
  String get help_contact_your_request => 'ТАНЫ ХҮСЭЛТ';

  @override
  String get help_contact_open_chat => 'Чат нээх';

  @override
  String get help_context_sent_from => 'Тусламж ба холбооноос илгээсэн';

  @override
  String help_context_photos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count зураг',
      one: '1 зураг',
    );
    return '$_temp0';
  }

  @override
  String get chat_official_badge => 'Албан ёсны';

  @override
  String get chat_team_reply_time => 'Ихэвчлэн 1 өдрийн дотор хариулдаг';

  @override
  String get connect_failed_load_discover_groups_error =>
      'Unable to load spaces';

  @override
  String get connect_failed_like_post_error => 'Unable to like post';

  @override
  String get connect_failed_unlike_post_error => 'Unable to unlike post';

  @override
  String get group_events_load_error =>
      'Unable to load events. Please try again.';

  @override
  String get group_events_empty => 'No events yet';

  @override
  String get group_events_empty_message =>
      'Create your first gathering — members will be notified.';

  @override
  String get group_event_create_button => 'Create event';

  @override
  String get group_event_new_title => 'New event';

  @override
  String group_event_step_of(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get group_event_step_about => 'About';

  @override
  String get group_event_cover_image => 'Cover image';

  @override
  String get group_event_add_cover_photo => 'Add cover photo';

  @override
  String get group_event_change_cover => 'Change';

  @override
  String get group_event_name_and_description => 'Name & description';

  @override
  String get group_event_name_label => 'Event name';

  @override
  String get group_event_name_hint => 'e.g. Wednesday group practice';

  @override
  String get group_event_description_label => 'Description (optional)';

  @override
  String get group_event_description_hint =>
      'What will you practise together? Anything to bring?';

  @override
  String get group_event_write => 'Write';

  @override
  String get group_event_preview => 'Preview';

  @override
  String get group_event_preview_empty => 'Nothing to preview yet';

  @override
  String get group_event_continue => 'Continue';

  @override
  String get group_event_name_required_hint => 'Add an event name to continue';

  @override
  String get group_event_languages_title => 'Event languages';

  @override
  String get group_event_languages_add => 'Add language';

  @override
  String get group_event_languages_hint =>
      'Preselected from your space\'s languages. Readers see the event in their language when it\'s available.';

  @override
  String get group_event_discard_title => 'Discard event?';

  @override
  String get group_event_discard_message => 'You\'ll lose what you\'ve entered';

  @override
  String get group_event_format_bold => 'Bold';

  @override
  String get group_event_format_italic => 'Italic';

  @override
  String get group_event_format_heading => 'Heading';

  @override
  String get group_event_format_bullet_list => 'Bullet list';

  @override
  String get group_event_format_numbered_list => 'Numbered list';

  @override
  String get group_event_format_link => 'Link';

  @override
  String get group_event_link_title => 'Insert link';

  @override
  String get group_event_link_text_hint => 'Text';

  @override
  String get group_event_link_url_hint => 'https://';

  @override
  String get group_event_link_insert => 'Insert';

  @override
  String get group_event_step_when_where => 'When & where';

  @override
  String get group_event_when => 'When';

  @override
  String get group_event_where => 'Where';

  @override
  String get group_event_one_time => 'One-time';

  @override
  String get group_event_recurring => 'Recurring';

  @override
  String get group_event_date => 'Date';

  @override
  String get group_event_start_date => 'Start date';

  @override
  String get group_event_end_date => 'End date';

  @override
  String get group_event_first_date => 'First date';

  @override
  String get group_event_choose_date => 'Choose a date';

  @override
  String get group_event_multi_day => 'Multi-day event';

  @override
  String get group_event_all_day => 'All day';

  @override
  String get group_event_all_day_hint => 'Shown as all day on the event page.';

  @override
  String get group_event_start_time => 'Start time';

  @override
  String get group_event_end_time => 'End time';

  @override
  String get group_event_add_start_time => 'Add start time';

  @override
  String get group_event_add_end_time => 'Add end time';

  @override
  String group_event_time_starts(String time) {
    return 'starts $time';
  }

  @override
  String group_event_time_ends(String time) {
    return 'ends $time';
  }

  @override
  String get group_event_timezone => 'Timezone';

  @override
  String get group_event_repeats => 'Repeats';

  @override
  String get group_event_choose_repeats => 'Choose how it repeats';

  @override
  String get group_event_duration => 'Duration';

  @override
  String get group_event_duration_decrease => 'Decrease duration';

  @override
  String get group_event_duration_increase => 'Increase duration';

  @override
  String group_event_duration_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String group_event_repeats_weekly(String weekday) {
    return 'Weekly on $weekday';
  }

  @override
  String group_event_repeats_monthly(String day) {
    return 'Monthly on the $day';
  }

  @override
  String group_event_repeats_monthly_lunar(String day) {
    return 'Monthly on the $day lunar day';
  }

  @override
  String group_event_repeats_yearly(String date) {
    return 'Yearly on $date';
  }

  @override
  String get group_event_repeats_yearly_lunar => 'Yearly on this lunar date';

  @override
  String get group_event_full_moon => 'Full moon';

  @override
  String get group_event_new_moon => 'New moon';

  @override
  String get group_event_gregorian => 'Gregorian';

  @override
  String get group_event_tibetan_lunar => 'Tibetan Lunar';

  @override
  String get group_event_next_dates => 'Next dates';

  @override
  String get group_event_repeats_hint => 'Options are based on the first date.';

  @override
  String get group_event_in_person => 'In person';

  @override
  String get group_event_live => 'Live';

  @override
  String get group_event_both => 'Both';

  @override
  String get group_event_venue => 'Venue';

  @override
  String get group_event_add_venue => 'Add venue location';

  @override
  String get group_event_venue_search_hint => 'Search area, street or landmark';

  @override
  String get group_event_venue_no_results => 'No places found';

  @override
  String get group_event_venue_search_error =>
      'Search isn\'t available right now';

  @override
  String get group_event_drop_pin => 'Drop a pin';

  @override
  String get group_event_drop_pin_hint => 'Choose the spot on a map';

  @override
  String get group_event_pin_marker => 'Event venue';

  @override
  String get group_event_selected_location => 'Selected location';

  @override
  String get group_event_pin_unnamed => 'Pinned location';

  @override
  String get group_event_confirm_location => 'Confirm location';

  @override
  String get group_event_name_location => 'Name the location';

  @override
  String get group_event_venue_name => 'Venue name';

  @override
  String get group_event_venue_name_hint => 'e.g. Vajrasattva Dharma Center';

  @override
  String get group_event_save_venue => 'Save venue';

  @override
  String get group_event_live_link => 'Live link';

  @override
  String get group_event_live_link_hint => 'youtube.com/… or a meeting link';

  @override
  String get group_event_use_channel_link => 'Use channel link';

  @override
  String get group_event_live_link_youtube_help =>
      'Your space\'s YouTube live. It plays inside WeBuddhist. Paste a different link to change it.';

  @override
  String get group_event_live_link_custom_help =>
      'Custom link. Viewers open it outside WeBuddhist.';

  @override
  String get group_event_live_link_invalid =>
      'That doesn\'t look like a link yet';

  @override
  String get group_event_pick_date_hint => 'Pick a date to continue';

  @override
  String get group_event_pick_repeats_hint =>
      'Choose how it repeats to continue';

  @override
  String get group_event_end_date_hint =>
      'End date must be after the start date';

  @override
  String get group_event_end_time_hint =>
      'End time must be after the start time';

  @override
  String get group_event_venue_hint => 'Choose a venue to continue';

  @override
  String get group_event_link_required_hint => 'Add a meeting link to continue';

  @override
  String get group_event_map_attribution => '© OpenStreetMap contributors';

  @override
  String get group_event_step_practices => 'Practices & videos';

  @override
  String get group_event_optional_note =>
      'Everything here is optional. You can add these details later.';

  @override
  String get group_event_practices_section => 'Event practices';

  @override
  String get group_event_add_practice => 'Add practice';

  @override
  String get group_event_practice_search_hint =>
      'Search your space\'s practices';

  @override
  String get group_event_practice_filter_all => 'All';

  @override
  String get group_event_practice_filter_content => 'Plans & series';

  @override
  String get group_event_practice_filter_collections => 'Chant books';

  @override
  String get group_event_practice_filter_accumulators => 'Accumulations';

  @override
  String get group_event_practice_rule =>
      'One plan or series and one chant collection per event. Add as many accumulations as you need.';

  @override
  String group_event_practice_replaced(String chosen, String previous) {
    return 'Choosing $chosen replaced $previous.';
  }

  @override
  String get group_event_practices_empty => 'No practices in this space yet';

  @override
  String get group_event_practices_load_error =>
      'Unable to load practices. Please try again.';

  @override
  String get group_event_practices_none_match => 'No practices match';

  @override
  String group_event_add_practices_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count practices',
      one: 'Add 1 practice',
      zero: 'Add practices',
    );
    return '$_temp0';
  }

  @override
  String get group_event_counted_by => 'Counted by';

  @override
  String get group_event_count_mode_title => 'Who adds the count?';

  @override
  String get group_event_count_mode_attendees => 'Attendees add in app';

  @override
  String get group_event_count_mode_attendees_hint =>
      'Each person adds their own recitations, during or after the event';

  @override
  String get group_event_count_mode_admin =>
      'Admin adds for in-person attendees';

  @override
  String get group_event_count_mode_admin_hint =>
      'You enter the group\'s count, i.e. people × rounds';

  @override
  String get group_event_count_mode_admin_short => 'Admin adds';

  @override
  String get group_event_count_mode_attendees_taken =>
      'Another accumulation already uses this. Attendees can add counts to only one accumulation per event.';

  @override
  String group_event_remove_practice(String title) {
    return 'Remove $title';
  }

  @override
  String get group_event_videos_section => 'About videos';

  @override
  String get group_event_videos_hint =>
      'Shown on the event\'s About page. Use them to introduce the event or explain what to expect.';

  @override
  String get group_event_add_video => 'Add video';

  @override
  String get group_event_video_link => 'YouTube link';

  @override
  String get group_event_video_link_hint => 'https://youtu.be/…';

  @override
  String get group_event_paste => 'Paste';

  @override
  String get group_event_video_loading => 'Getting video details…';

  @override
  String get group_event_video_invalid =>
      'That doesn\'t look like a YouTube link. Paste a link from YouTube.';

  @override
  String get group_event_video_source => 'YouTube';

  @override
  String get group_event_video_untitled => 'YouTube video';

  @override
  String get group_event_remove_video => 'Remove video';

  @override
  String get group_event_skip => 'Skip';

  @override
  String get group_event_step_review => 'Review & publish';

  @override
  String get group_event_review_event => 'Event';

  @override
  String get group_event_review_settings => 'Settings';

  @override
  String get group_event_review_name => 'Name';

  @override
  String get group_event_review_languages => 'Languages';

  @override
  String get group_event_review_when => 'When';

  @override
  String get group_event_review_where => 'Where';

  @override
  String get group_event_review_live_link => 'Live link';

  @override
  String get group_event_review_practices => 'Practices';

  @override
  String get group_event_review_videos => 'About videos';

  @override
  String get group_event_review_event_settings => 'Event settings';

  @override
  String get group_event_review_none => 'None';

  @override
  String get group_event_review_tap_hint => 'Tap any row to change it.';

  @override
  String get group_event_review_notify_hint =>
      'Members are notified when you publish.';

  @override
  String group_event_review_more(String first, int count) {
    return '$first + $count more';
  }

  @override
  String group_event_review_recurring_from(
    String rule,
    String times,
    String date,
  ) {
    return '$rule · $times · from $date';
  }

  @override
  String get group_event_review_youtube_live => 'YouTube live';

  @override
  String get group_event_review_online => 'Online';

  @override
  String get group_event_chat_on => 'Chat on';

  @override
  String get group_event_chat_off => 'Chat off';

  @override
  String get group_event_notifications_on => 'Notifications on';

  @override
  String get group_event_notifications_off => 'Notifications off';

  @override
  String get group_event_all_intentions => 'All intentions';

  @override
  String group_event_intentions_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count intentions',
      one: '1 intention',
    );
    return '$_temp0';
  }

  @override
  String get group_event_publish => 'Publish';

  @override
  String get group_event_publish_error =>
      'Unable to publish the event. Please try again';

  @override
  String get group_event_settings_title => 'Event settings';

  @override
  String get group_event_settings_chat => 'Event chat';

  @override
  String get group_event_settings_chat_hint =>
      'Gives the event its own chat, where members can talk and post prayer requests.';

  @override
  String get group_event_settings_notifications => 'Notifications';

  @override
  String get group_event_settings_notifications_hint =>
      'The notice when you publish, the reminder before it starts, and any you send yourself.';

  @override
  String get group_event_settings_intentions => 'Prayer intentions';

  @override
  String get group_event_settings_intentions_hint =>
      'Leave all unchecked to allow every intention.';

  @override
  String get group_event_settings_intentions_error =>
      'Unable to load intentions right now.';

  @override
  String get group_event_published_title => 'Published';

  @override
  String group_event_published_headline(String name) {
    return '$name is live';
  }

  @override
  String group_event_published_message(String group) {
    return 'Members of $group have been notified. You can edit it any time from the event page.';
  }

  @override
  String get group_event_published_message_silent =>
      'You can edit it any time from the event page.';

  @override
  String get group_event_view_event => 'View event';

  @override
  String get group_event_drafts_section => 'Drafts';

  @override
  String get group_event_draft_label => 'Draft';

  @override
  String get group_event_draft_untitled => 'Untitled event';

  @override
  String get group_event_draft_menu_continue => 'Continue editing';

  @override
  String get group_event_draft_menu_delete => 'Delete draft';

  @override
  String get group_event_draft_menu_delete_hint => 'This can\'t be undone';

  @override
  String get group_event_draft_saved => 'Saved as draft';

  @override
  String get group_event_draft_save_error =>
      'Unable to save the draft. Please try again';

  @override
  String get group_event_draft_deleted => 'Draft deleted';

  @override
  String get group_event_draft_delete_error =>
      'Unable to delete the draft. Please try again';

  @override
  String get group_event_draft_delete_title => 'Delete draft?';

  @override
  String get group_event_draft_delete_message =>
      'This draft will be permanently removed';

  @override
  String get group_event_edit_draft_title => 'Edit draft';

  @override
  String get group_event_edit_title => 'Edit event';

  @override
  String get group_event_save_changes => 'Save changes';

  @override
  String get group_event_changes_saved => 'Changes saved';

  @override
  String get group_event_manage => 'Manage event';

  @override
  String get group_event_manage_details => 'Details';

  @override
  String get group_event_manage_counts => 'Counts';

  @override
  String get group_event_manage_accumulations => 'Accumulations';

  @override
  String get group_event_manage_admin_adds_pending => 'Admin adds';

  @override
  String group_event_manage_admin_adds(String count) {
    return 'Admin adds · $count so far';
  }

  @override
  String get group_event_manage_attendees_add_pending => 'Attendees add in app';

  @override
  String group_event_manage_attendees_add(String count, int people) {
    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: 'Attendees add in app · $count from $people people',
      one: 'Attendees add in app · $count from 1 person',
    );
    return '$_temp0';
  }

  @override
  String get group_event_manage_add_count => 'Add count';

  @override
  String get group_event_manage_no_accumulations =>
      'This event has no accumulations.';

  @override
  String get group_event_manage_recurring_note =>
      'Attendee lists aren\'t kept for recurring events. Counts add up across all sessions.';

  @override
  String group_event_in_person_of_target(String count, String target) {
    return '$count of $target';
  }

  @override
  String group_event_in_person_in_total(String count) {
    return '$count in total';
  }

  @override
  String get group_event_in_person_legend_app => 'App';

  @override
  String get group_event_in_person_legend_in_person => 'In person';

  @override
  String get group_event_in_person_add_day => 'Add day';

  @override
  String get group_event_in_person_day => 'Day';

  @override
  String get group_event_in_person_count => 'Count';

  @override
  String get group_event_in_person_empty => 'No in-person counts yet.';

  @override
  String get group_event_in_person_invalid_count =>
      'Enter a whole number of at least 1';

  @override
  String get group_event_in_person_added => 'In-person count added';

  @override
  String get group_event_in_person_updated => 'In-person count updated';

  @override
  String get group_event_in_person_deleted => 'In-person count deleted';

  @override
  String get group_event_in_person_delete_title => 'Delete in-person count?';

  @override
  String group_event_in_person_delete_message(String count, String day) {
    return '$count for $day will be taken off the accumulation\'s total.';
  }

  @override
  String get group_event_in_person_exists =>
      'That day already has a count. Edit it instead.';

  @override
  String get group_event_in_person_no_accumulation =>
      'Link a group accumulation to this event to record in-person counts.';

  @override
  String get group_event_in_person_save_error => 'Could not save the count.';

  @override
  String get group_event_in_person_load_more => 'Load more';

  @override
  String get mala_failed_load_catalogue_error => 'Unable to load catalogue';

  @override
  String get chant_collection_reload_error =>
      'Unable to reload chant book to reorder';

  @override
  String get chant_collection_reorder_error => 'Unable to reorder chants';

  @override
  String get timer_duration_label => 'DURATION';

  @override
  String get timer_ambient_sound_label => 'AMBIENT SOUND';

  @override
  String get timer_begin_session => 'Begin session';

  @override
  String get timer_save_changes => 'Save changes';

  @override
  String get timer_new_title => 'New timer';

  @override
  String get timer_title_hint => 'Title...';

  @override
  String get timer_edit_title => 'Edit timer';

  @override
  String get timer_your_timers => 'Your timers';

  @override
  String get timer_ambient_sounds_title => 'Ambient sounds';

  @override
  String get timer_ambient_sound_none => 'Default (no sound)';

  @override
  String get timer_ambient_sounds_load_error => 'Unable to load ambient sounds';

  @override
  String get timer_volume_label => 'VOLUME';

  @override
  String get timer_duration_title => 'Duration';

  @override
  String get timer_edit => 'Edit timer';

  @override
  String get timer_delete => 'Delete timer';

  @override
  String get timer_delete_title => 'Delete timer?';

  @override
  String get timer_delete_message =>
      'This timer will be removed from your timers.';

  @override
  String get timer_duration_must_be_greater_than_error =>
      'Duration must be greater than 0';

  @override
  String get timer_duplicate_setup =>
      'A timer with this duration, sound, and title already exists.';

  @override
  String get splash_tagline_1 => 'Бид буддистууд хамтдаа бясалгадаг';

  @override
  String get splash_tagline_2 => 'Бид буддистууд өдөр бүр бясалгадаг';

  @override
  String get timer_create_custom => 'Create a custom timer';

  @override
  String get timer_starting => 'Starting...';

  @override
  String get timer_duration_hours => 'hours';

  @override
  String get timer_duration_hr => 'hr';

  @override
  String get timer_duration_sec => 'sec';

  @override
  String get timer_resume => 'Resume';

  @override
  String get timer_paused_caption => 'Paused · tap to resume';

  @override
  String get timer_discard_title => 'Discard this session?';

  @override
  String timer_discard_message(String elapsed) {
    return 'Your $elapsed of practice won’t be saved';
  }

  @override
  String get timer_save_session => 'Save session';

  @override
  String get timer_session_saved => 'Session saved';

  @override
  String get timer_session_complete => 'Session complete';

  @override
  String timer_saved_to_practice(String elapsed) {
    return '$elapsed · saved to your practice';
  }

  @override
  String get reader_display_title => 'Харагдац';

  @override
  String get text_size => 'Бичвэрийн хэмжээ';

  @override
  String get reader_more_settings => 'Бусад тохиргоо';

  @override
  String get reader_spacing => 'Зай';

  @override
  String get reader_spacing_compact => 'Нягт';

  @override
  String get reader_spacing_normal => 'Ердийн';

  @override
  String get reader_spacing_relaxed => 'Сул';

  @override
  String get reader_background => 'Дэвсгэр';

  @override
  String get reader_background_rice_paper => 'Будааны цаас';

  @override
  String get reader_background_gold => 'Алтан';

  @override
  String get reader_background_sky => 'Тэнгэр';

  @override
  String get reader_background_white => 'Цагаан';

  @override
  String get reader_background_plum => 'Чавга';

  @override
  String get reader_background_temple_red => 'Сүмийн улаан';

  @override
  String get reader_background_robe_saffron => 'Нөмрөгийн шар';

  @override
  String get reader_in_the_text => 'Эх бичвэрт';

  @override
  String get reader_ritual_instructions => 'Зан үйлийн заавар';

  @override
  String get reader_verse_numbers => 'Шүлгийн дугаар';

  @override
  String get reader_change_languages => 'Хэл солих';

  @override
  String get reader_live_paused => 'Түр зогссон';

  @override
  String get reader_text_smaller => 'Жижиг бичвэр';

  @override
  String get reader_text_larger => 'Том бичвэр';

  @override
  String reader_section_position(String current, String total) {
    return 'Бүлэг $current / $total';
  }

  @override
  String reader_round_position(String current, String total) {
    return 'Тойрог $current / $total';
  }

  @override
  String reader_round_number(String current) {
    return 'Тойрог $current';
  }

  @override
  String reader_count_position(String current, String total) {
    return '$current / $total';
  }

  @override
  String reader_show_script_in(String language) {
    return '$language-г харуулах';
  }

  @override
  String reader_verse_label(String number) {
    return 'Шүлэг $number';
  }

  @override
  String get reader_tab_commentary => 'Тайлбар';

  @override
  String get reader_tab_versions => 'Хувилбарууд';

  @override
  String get chants_filter_all => 'Бүгд';

  @override
  String get chants_chant_books => 'Магтаалын ном';

  @override
  String get chants_filter_single_chants => 'Дан магтаал';

  @override
  String get chants_my_chant_books_title => 'Миний магтаалын ном';

  @override
  String get chants_text_only => 'Зөвхөн бичвэртэй магтаал';

  @override
  String get chants_from_your_spaces => 'Таны орон зайнаас';

  @override
  String get chants_explore_more => 'Бусдыг судлах';

  @override
  String get chants_create_chant_book => 'Магтаалын ном';

  @override
  String get chants_open_chant => 'Магтаал нээх';

  @override
  String get chants_your_spaces => 'Таны орон зайнууд';

  @override
  String get chants_other_spaces => 'Бусад орон зай';

  @override
  String get chants_search_hint_chant_books =>
      'Магтаал болон магтаалын ном хайх';

  @override
  String get chants_cant_find => 'Хайж буй бичвэрээ олсонгүй юу?';

  @override
  String get chants_request_text => 'Бичвэр хүсэх';

  @override
  String get chants_request_done => 'Хүсэлт илгээсэн';

  @override
  String get chants_request_sent => 'Баярлалаа. Таны хүсэлтийг хүлээн авлаа.';

  @override
  String get chants_request_limit =>
      'Та өнөөдөр олон хүсэлт илгээсэн байна. Дараа дахин оролдоно уу.';

  @override
  String get chants_with_audio => 'Аудиотой магтаал';

  @override
  String get chants_audio_chants => 'Аудио магтаал';

  @override
  String get reader_no_resources_title =>
      'Энэ хэсэгт тайлбар эсвэл хувилбар байхгүй байна';

  @override
  String get reader_no_resources_subtitle =>
      'Бид шинэ судар тогтмол нэмдэг; удахгүй дахин шалгаарай';

  @override
  String get mala_section_practice => 'Дадлага';

  @override
  String get mala_section_appearance => 'Харагдах байдал';

  @override
  String get mala_section_save_share => 'Хадгалах ба хуваалцах';

  @override
  String get mala_mantra_animation => 'Тарнины хөдөлгөөн';

  @override
  String get mala_play_animation => 'Хөдөлгөөн тоглуулах';

  @override
  String get mala_speed => 'Хурд';

  @override
  String get mala_animation_off => 'Унтраалттай';

  @override
  String get mala_bead_style => 'Мөхлөгийн загвар';

  @override
  String get mala_bead_default => 'Үндсэн';

  @override
  String get mala_use_this_style => 'Энэ загварыг ашиглах';

  @override
  String get mala_bead_style_updated => 'Мөхлөгийн загвар шинэчлэгдлээ';

  @override
  String get mala_change_image => 'Зураг солих';

  @override
  String get mala_use_image => 'Ашиглах';

  @override
  String get mala_restore_default_image => 'Үндсэн рүү буцаах';

  @override
  String get mala_image_updated => 'Зураг шинэчлэгдлээ';

  @override
  String get mala_images_empty => 'Зураг байхгүй';

  @override
  String get mala_images_load_error => 'Зургийг ачаалж чадсангүй';

  @override
  String get mala_bookmarked => 'Хавчуурганд нэмсэн';

  @override
  String get mala_beads_load_error => 'Мөхлөгийн загваруудыг ачаалж чадсангүй';

  @override
  String get mala_appearance_save_failed =>
      'Хадгалж чадсангүй. Дахин оролдоно уу';

  @override
  String get session_search_plans_hint => 'Төлөвлөгөө хайх';

  @override
  String get session_search_chants_hint => 'Магтаал хайх';

  @override
  String get session_search_malas_hint => 'Эрхи хайх';

  @override
  String get session_search_timers_hint =>
      'Нэр эсвэл хугацаагаар цаг хэмжигч хайх';

  @override
  String search_min_query_length(int count) {
    return 'Хайхын тулд дор хаяж $count тэмдэгт бичнэ үү';
  }

  @override
  String get practice_next_session => 'Дараагийн хичээл';

  @override
  String practice_more_in_session(int count) {
    return 'Энэ хичээлд +$count бусад';
  }

  @override
  String get practice_from_your_spaces => 'Таны орон зайнаас';

  @override
  String get practice_discover_more => 'Илүү ихийг судлах';

  @override
  String get practice_space_accumulations => 'Орон зайн хуримтлал';

  @override
  String get practice_no_space_accumulations =>
      'Одоогоор бусад орон зайн хуримтлал алга';

  @override
  String get practice_search_hint => 'Бясалгал хайх';

  @override
  String get practice_search_recent => 'Сүүлд';

  @override
  String practice_search_no_results(String query) {
    return '\"$query\"-д тохирох илэрц алга';
  }

  @override
  String get practice_popular_practices => 'Түгээмэл бясалгалууд';

  @override
  String get practice_start_routine => 'Дадал эхлүүлэх';

  @override
  String get practice_start_routine_hint =>
      'Эсвэл дадлага дээр дараад \"Миний дадлагад нэмэх\"-ийг сонгоно уу.';

  @override
  String get plan_day_locked => 'Энэ өдөр түгжигдсэн байна';

  @override
  String plan_day_opens_at(String date) {
    return '$date-нд нээгдэнэ';
  }

  @override
  String get connect_create_a_space => 'Орон зай үүсгэх';

  @override
  String get space_create_title => 'Дадлагын орон зай үүсгэх';

  @override
  String get space_create_logo => 'Лого';

  @override
  String get space_create_banner => 'Баннер';

  @override
  String get space_create_optional => '(Заавал биш)';

  @override
  String get space_create_change_logo => 'Лого солих';

  @override
  String get space_create_change_banner => 'Баннер солих';

  @override
  String get space_create_upload_photo => 'Зургаасаа оруулах';

  @override
  String get space_create_choose_preset => 'Бэлэн зургаас сонгох';

  @override
  String get space_create_use => 'Ашиглах';

  @override
  String get space_create_title_and_about => 'Гарчиг ба танилцуулга';

  @override
  String get space_create_add_language => 'Хэл нэмэх';

  @override
  String space_create_title_label(String language) {
    return '$language гарчиг';
  }

  @override
  String space_create_description_label(String language) {
    return '$language тайлбар';
  }

  @override
  String get space_create_description_hint => 'Орон зайн товч тайлбар';

  @override
  String get space_create_title_required => 'Гарчиг оруулна уу';

  @override
  String get space_create_visibility => 'Энэ орон зайг';

  @override
  String get space_create_private => 'Хувийн';

  @override
  String get space_create_public => 'Нийтийн';

  @override
  String get space_create_tradition => 'Уламжлал';

  @override
  String get space_create_tradition_required => 'Уламжлал сонгоно уу';

  @override
  String space_create_terms_agree(String terms) {
    return 'Би $terms-ийг уншиж, зөвшөөрч байна';
  }

  @override
  String get space_create_terms_link => 'Үйлчилгээний нөхцөл';

  @override
  String get space_create_success => 'Таны дадлагын орон зай бэлэн боллоо';

  @override
  String get space_create_failed =>
      'Орон зай үүсгэж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_create_publish_failed =>
      'Орон зай хадгалагдсан ч нийтлэгдэж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_create_name_rejected =>
      'Орон зайн нэрэнд зохисгүй үг байна. Өөрчлөөд дахин оролдоно уу.';

  @override
  String get space_edit_title => 'Орон зайг засах';

  @override
  String get space_edit_load_failed =>
      'Энэ орон зайг ачаалж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_edit_save => 'Өөрчлөлтийг хадгалах';

  @override
  String get space_edit_saved => 'Өөрчлөлт хадгалагдлаа';

  @override
  String get space_edit_save_failed =>
      'Өөрчлөлтийг хадгалж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_edit_markdown_hint =>
      'Markdown дэмжинэ. Урьдчилан харахын тулд нүд дээр дарна уу.';

  @override
  String get space_edit_links => 'Холбоосууд';

  @override
  String get space_edit_links_subtitle => 'Вэбсайт ба сошиал';

  @override
  String get space_edit_add_link => '+ Холбоос нэмэх';

  @override
  String get space_edit_link_type => 'Төрөл';

  @override
  String get space_edit_link_url => 'URL';

  @override
  String get space_edit_link_invalid => 'Энэ төрөлд тохирох холбоос оруулна уу';

  @override
  String get space_edit_remove_link => 'Холбоос устгах';

  @override
  String get about_social_email => 'Имэйл';

  @override
  String get space_settings_title => 'Бүлгийн тохиргоо';

  @override
  String get space_settings_profile => 'Профайл';

  @override
  String get space_settings_edit_details => 'Мэдээлэл засах';

  @override
  String get space_settings_edit_details_subtitle =>
      'Нэр, тайлбар, нүүр зураг, уламжлал';

  @override
  String get space_settings_notifications => 'Мэдэгдэл';

  @override
  String get space_settings_delete => 'Бүлгийг устгах';

  @override
  String get space_settings_delete_confirm_title => 'Энэ бүлгийг устгах уу?';

  @override
  String get space_settings_delete_confirm_message =>
      'Бүлэг болон доторх бүх зүйл бүх гишүүдэд устгагдана. Үүнийг буцаах боломжгүй.';

  @override
  String get space_settings_delete_failed =>
      'Бүлгийг устгаж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_settings_deleted => 'Бүлэг устгагдлаа';

  @override
  String get space_accumulator_create_title => 'Хуримтлал үүсгэх';

  @override
  String get space_accumulator_edit_title => 'Хуримтлал засах';

  @override
  String get space_accumulator_cover => 'Нүүр зураг';

  @override
  String get space_accumulator_change_image => 'Зураг солих';

  @override
  String get space_accumulator_cover_required => 'Нүүр зураг нэмнэ үү';

  @override
  String get space_accumulator_description_required => 'Тайлбар оруулна уу';

  @override
  String get space_accumulator_target => 'Зорилтот тоо';

  @override
  String get space_accumulator_target_hint => 'ж.нь 10000';

  @override
  String get space_accumulator_target_invalid =>
      '1 буюу түүнээс их бүхэл тоо оруулна уу';

  @override
  String get space_accumulator_start_date => 'Эхлэх огноо';

  @override
  String get space_accumulator_end_date => 'Дуусах огноо';

  @override
  String get space_accumulator_choose_date => 'Огноо сонгох';

  @override
  String get space_accumulator_end_before_start =>
      'Дуусах огноо эхлэх огнооноос өмнө байж болохгүй';

  @override
  String get space_accumulator_preset => 'Холбосон загвар';

  @override
  String get space_accumulator_preset_none => 'Байхгүй (заавал биш)';

  @override
  String get space_accumulator_preset_help =>
      'Хэрэглэгчид тоолдог нийтийн загвар (тарни ба/эсвэл бичвэр)-т холбох нь заавал биш.';

  @override
  String get space_accumulator_mantra => 'Тарни';

  @override
  String get space_accumulator_mantra_search => 'Тарни хайх';

  @override
  String get space_accumulator_mantra_help =>
      'Заавал биш. Загварын тарнийн оронд ашиглагдана. Нийтийн сан болон энэ бүлгийн өөрийн тарнийг харуулна.';

  @override
  String get space_accumulator_mantra_preset_conflict =>
      'Энэ бүлгийн өөрийн тарнийг холбосон загвартай хамт ашиглах боломжгүй. Сангийн тарни сонгох эсвэл загварыг хасна уу.';

  @override
  String get space_accumulator_mantra_empty => 'Тарни олдсонгүй';

  @override
  String get space_accumulator_mantras_load_failed => 'Тарни ачаалж чадсангүй.';

  @override
  String get space_accumulator_bead => 'Эрхийн мөхлөг';

  @override
  String get space_accumulator_links_subtitle => 'Видео болон бусад холбоос';

  @override
  String get space_accumulator_link_invalid =>
      'https://-ээр эхэлсэн вэб хаяг оруулна уу';

  @override
  String get space_accumulator_created => 'Хуримтлал үүсгэлээ';

  @override
  String get space_accumulator_save_failed =>
      'Хуримтлалыг хадгалж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_accumulator_load_failed => 'Хуримтлалыг ачаалж чадсангүй.';

  @override
  String get space_accumulator_delete_message =>
      'Энэ нь бүх гишүүдэд устгагдана. Үүнийг буцаах боломжгүй.';

  @override
  String get space_practices_title => 'Дадлага';

  @override
  String get space_practices_add_accumulator => 'Хуримтлал нэмэх';

  @override
  String get space_practices_new_chant_book => 'Шинэ магтаалын ном';

  @override
  String get space_practices_empty_title => 'Одоогоор дадлага алга';

  @override
  String get space_practices_empty_message =>
      'Гишүүд хамтдаа дадлага хийх хуримтлал эсвэл магтаалын ном нэмнэ үү.';

  @override
  String get space_practices_add => 'Дадлага нэмэх';

  @override
  String get space_practices_drafts => 'Ноорог';

  @override
  String get space_practice_deleted => 'Дадлага устгагдлаа';

  @override
  String get space_practice_delete_failed =>
      'Устгаж чадсангүй. Дахин оролдоно уу.';

  @override
  String get space_practices_drafts_load_failed =>
      'Ноорог магтаалын номуудыг ачаалж чадсангүй.';

  @override
  String get calendar_settings_title => 'Calendar settings';

  @override
  String get calendar_menu_calendars => 'Calendars';

  @override
  String get calendar_menu_birthday => 'Birthday';

  @override
  String get calendar_choose_calendars => 'Choose calendars';

  @override
  String calendar_default_label(String name) {
    return '$name (default)';
  }

  @override
  String get calendar_from_your_groups => 'From your groups';

  @override
  String calendar_intro_calendars(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names calendars',
      one: '$names calendar',
    );
    return '$_temp0';
  }

  @override
  String calendar_list_and(String first, String last) {
    return '$first and $last';
  }

  @override
  String get calendar_change => 'Change';

  @override
  String get calendar_more_options => 'More options';

  @override
  String get calendar_todays_astrology => 'Today’s astrology';

  @override
  String get calendar_astrology => 'Astrology';

  @override
  String calendar_day_repeated(String day) {
    return 'Day $day (repeated)';
  }

  @override
  String calendar_day_number(String day) {
    return 'Day $day';
  }

  @override
  String calendar_tibetan_year(String year) {
    return 'Tibetan year $year';
  }

  @override
  String calendar_show_more_count(int count) {
    return 'Show $count more';
  }

  @override
  String get calendar_observance_medicine_buddha => 'Medicine Buddha Day';

  @override
  String get calendar_observance_guru_rinpoche => 'Guru Rinpoche Day';

  @override
  String get calendar_observance_dakini => 'Dakini Day';

  @override
  String get calendar_observance_losar => 'Losar · Tibetan New Year';

  @override
  String get calendar_observance_uposatha_eve => 'Упосатын өмнөх өдөр';

  @override
  String get calendar_astrology_yours => 'Your astrology';

  @override
  String get calendar_astrology_general => 'General astrology';

  @override
  String calendar_astrology_month(String designation) {
    return 'Month: $designation';
  }

  @override
  String get calendar_birth_sign => 'Birth sign';

  @override
  String get calendar_tibetan_age => 'Tibetan age';

  @override
  String get calendar_birth_mewa => 'Birth mewa';

  @override
  String get calendar_la_rests_at => 'La rests at';

  @override
  String get calendar_gu_mig_title => 'Gu-mig year';

  @override
  String get calendar_gu_mig_body =>
      ' — a year traditionally met with extra care and protective practice.';

  @override
  String get calendar_five_energies => 'Your five energies';

  @override
  String get calendar_energy => 'Energy';

  @override
  String get calendar_this_year => 'This year';

  @override
  String get calendar_energy_life_force => 'Life force (sog)';

  @override
  String get calendar_energy_body => 'Body (lü)';

  @override
  String get calendar_energy_power => 'Power (wangthang)';

  @override
  String get calendar_energy_wind_horse => 'Wind horse (lungta)';

  @override
  String get calendar_energy_soul => 'Soul (la)';

  @override
  String get calendar_rating_very_good => 'Very good';

  @override
  String get calendar_rating_good => 'Good';

  @override
  String get calendar_rating_neutral => 'Neutral';

  @override
  String get calendar_rating_bad => 'Bad';

  @override
  String get calendar_rating_very_bad => 'Very bad';

  @override
  String get calendar_days_of_week => 'Your days of the week';

  @override
  String get calendar_soul_day => 'Soul day';

  @override
  String get calendar_life_force_day => 'Life-force day';

  @override
  String get calendar_obstacle_day => 'Obstacle day';

  @override
  String get calendar_add_birthday_prompt =>
      'Add your birthday to see your birth sign, five energies and days of the week.';

  @override
  String get calendar_add_birthday => 'Add birthday';

  @override
  String get calendar_daily_guidance => 'Daily guidance';

  @override
  String get calendar_lunar_mansion => 'Lunar mansion';

  @override
  String get calendar_solar_term => 'Solar term';

  @override
  String get calendar_auspicious_times => 'Auspicious times';

  @override
  String get calendar_torma_offering => 'Torma offering';

  @override
  String get calendar_empty_vase => 'Empty vase';

  @override
  String get calendar_avoid => 'Avoid';

  @override
  String get calendar_guidance_naga_day => 'Naga day';

  @override
  String get calendar_guidance_flag_day => 'Prayer flags';

  @override
  String get calendar_guidance_fire_ritual => 'Fire ritual';

  @override
  String get calendar_guidance_hair_cutting => 'Hair cutting';

  @override
  String get calendar_guidance_inauspicious_day => 'Inauspicious day';

  @override
  String get calendar_status_very_auspicious => 'very auspicious';

  @override
  String get calendar_status_auspicious => 'auspicious';

  @override
  String get calendar_status_neutral => 'neutral';

  @override
  String get calendar_status_avoid => 'avoid';

  @override
  String get calendar_status_caution => 'caution';

  @override
  String get calendar_status_not_recommended => 'not recommended';

  @override
  String calendar_guidance_tag(String type, String status) {
    return '$type: $status';
  }

  @override
  String get calendar_astrology_unavailable =>
      'Astrology isn’t available for this day yet.';

  @override
  String get calendar_birthday_title => 'Birthday';

  @override
  String get calendar_birthday_privacy =>
      'Only you can see your birthday. It’s used for your astrology.';

  @override
  String get calendar_remove_birthday => 'Remove birthday';

  @override
  String get calendar_birthday_removed => 'Birthday removed';

  @override
  String get calendar_offline_toast => 'You’re offline. Showing saved dates.';

  @override
  String get calendar_load_failed_toast => 'Couldn’t load the calendar.';

  @override
  String get calendar_try_again => 'Try again';

  @override
  String get guest_name_title => 'Таныг хэн гэж дуудах вэ?';

  @override
  String get guest_name_subtitle =>
      'Зочноор үргэлжлүүлэхийн тулд нэрээ оруулна уу. Хийсэн зүйлээ хадгалахын тулд хүссэн үедээ нэвтэрч болно.';

  @override
  String get guest_name_hint => 'Таны нэр';

  @override
  String get guest_name_required => 'Үргэлжлүүлэхийн тулд нэрээ оруулна уу.';

  @override
  String get login_error_guest_too_many =>
      'Энэ сүлжээнээс хэт олон зочин нэгдсэн байна. Дараа дахин оролдоно уу.';

  @override
  String get guest_activity_added_to_account =>
      'Зочноор хийсэн зүйлс тань бүртгэлд тань нэмэгдлээ.';

  @override
  String get space_entry_event_missing => 'Энэ арга хэмжээ олдсонгүй.';

  @override
  String get event_prayer_sign_in_hint =>
      'Залбирлын хүсэлт нэмж, бусдын төлөө залбирахын тулд нэвтэрнэ үү.';

  @override
  String get event_live_tab_text => 'Судар';

  @override
  String get home_live_events => 'Шууд арга хэмжээ';

  @override
  String get event_prayer_voice_hint => 'Эсвэл хүсэлтээ дуугаар хэлээрэй';

  @override
  String get event_prayer_voice_add_more => 'Дуугаар нэмж хэлэх';

  @override
  String get event_prayer_voice_start => 'Залбирлын хүсэлтээ дуугаар хэлэх';

  @override
  String get event_prayer_voice_listening => 'Сонсож байна…';

  @override
  String get event_prayer_voice_cancel => 'Бичлэгийг устгах';

  @override
  String get event_prayer_voice_done => 'Хэлж дууссан';

  @override
  String get event_prayer_voice_transcribing => 'Таны үгийг бичиж байна…';

  @override
  String event_prayer_voice_seconds_left(int seconds) {
    return '$seconds секунд үлдлээ';
  }

  @override
  String get event_prayer_voice_nothing_heard =>
      'Юу ч сонсогдсонгүй. Дахин оролдоно уу.';

  @override
  String get event_prayer_voice_failed =>
      'Дуу хоолойг текст болгож чадсангүй. Дахин оролдох эсвэл хүсэлтээ бичнэ үү.';

  @override
  String get event_prayer_voice_mic_off =>
      'Микрофон унтраалттай байна — Тохиргооноос асаана уу';

  @override
  String get event_prayer_too_long => 'Хэт урт байна — хүсэлтээ богиносгоно уу';

  @override
  String get learn_tab_for_you => 'For you';

  @override
  String get learn_tab_following => 'Following';

  @override
  String get learn_like => 'Like';

  @override
  String get learn_comments => 'Comments';

  @override
  String get learn_save => 'Save';

  @override
  String get learn_saved => 'Saved';

  @override
  String get learn_share => 'Share';

  @override
  String get learn_more_options => 'More options';

  @override
  String get learn_caption_more => 'more';

  @override
  String get learn_source => 'Source';

  @override
  String learn_source_named(String title) {
    return 'Source: $title';
  }

  @override
  String get learn_description_open => 'Opens the description';

  @override
  String get learn_description_close => 'Close description';

  @override
  String get learn_description_likes => 'Likes';

  @override
  String get learn_join => 'Join';

  @override
  String learn_open_space(String space) {
    return 'Open $space';
  }

  @override
  String get learn_following_empty_title => 'Join practice spaces';

  @override
  String get learn_following_empty_body =>
      'Posts from spaces you join show here, newest first.';

  @override
  String get learn_discover_spaces => 'Discover spaces';

  @override
  String get learn_following_guest_title => 'Sign in to follow spaces';

  @override
  String get learn_following_guest_body =>
      'Reels from the spaces you join show here.';

  @override
  String get learn_sign_in => 'Sign in';

  @override
  String get learn_feed_empty_title => 'Nothing to watch yet';

  @override
  String get learn_feed_empty_body =>
      'Short teachings from practice spaces will show here.';

  @override
  String get learn_feed_error => 'Couldn\'t load teachings';

  @override
  String get learn_retry => 'Try again';

  @override
  String get learn_comments_empty => 'No comments yet. Start the conversation.';

  @override
  String get learn_comments_error => 'Couldn\'t load comments';

  @override
  String get learn_comment_delete => 'Delete comment';

  @override
  String get learn_comment_delete_not_yours =>
      'You can only delete your own comments';

  @override
  String get learn_not_interested => 'Not interested';

  @override
  String get learn_not_interested_done => 'You\'ll see fewer posts like this';

  @override
  String get learn_undo => 'Undo';

  @override
  String get learn_report => 'Report';

  @override
  String get learn_report_sent =>
      'Thanks. The space\'s moderators will review it.';

  @override
  String get learn_auto_advance => 'Auto-advance';

  @override
  String get learn_auto_advance_body => 'Go to the next post when one ends';

  @override
  String get learn_action_failed => 'Something went wrong. Please try again.';

  @override
  String learn_image_label(int index, int total) {
    return 'Image $index of $total';
  }

  @override
  String get learn_play => 'Play';

  @override
  String get learn_scrub_hint => 'Drag to seek · hold right edge for 2x';

  @override
  String get learn_speed_2x => '2x';

  @override
  String get learn_clean_view_exit => 'Show post details and buttons';
}
