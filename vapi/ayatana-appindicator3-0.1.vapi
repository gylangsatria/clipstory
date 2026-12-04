/* Minimal Vala binding for libayatana-appindicator (AppIndicator namespace).
   Cukup untuk pemakaian ClipStory; dibuat manual karena bindings bawaan
   menarik dependensi Dbusmenu-0.4 yang tidak diperlukan. */
[CCode (cheader_filename = "libayatana-appindicator/app-indicator.h")]
namespace AppIndicator {
	[CCode (type_check_function = "APP_IS_INDICATOR", type_id = "app_indicator_get_type ()", cname = "AppIndicator")]
	public class Indicator : GLib.Object {
		[CCode (cname = "app_indicator_new")]
		public Indicator (string id, string icon_name, IndicatorCategory category);
		[CCode (cname = "app_indicator_set_status")]
		public void set_status (IndicatorStatus status);
		[CCode (cname = "app_indicator_set_menu")]
		public void set_menu (Gtk.Menu menu);
		[CCode (cname = "app_indicator_set_title")]
		public void set_title (string title);
		[CCode (cname = "app_indicator_set_secondary_activate_target")]
		public void set_secondary_activate_target (Gtk.Widget? menuitem);
		[CCode (cname = "app_indicator_set_icon_full")]
		public void set_icon_full (string icon_name, string icon_desc);
		[CCode (cname = "app_indicator_get_status")]
		public IndicatorStatus get_status ();
	}

	[CCode (cname = "AppIndicatorCategory", cprefix = "APP_INDICATOR_CATEGORY_")]
	public enum IndicatorCategory {
		APPLICATION_STATUS,
		COMMUNICATIONS,
		HARDWARE,
		SYSTEM_SERVICES,
		OTHER
	}

	[CCode (cname = "AppIndicatorStatus", cprefix = "APP_INDICATOR_STATUS_")]
	public enum IndicatorStatus {
		PASSIVE,
		ACTIVE,
		ATTENTION
	}
}
