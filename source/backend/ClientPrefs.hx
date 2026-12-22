package backend;

import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import states.EXETitle;
import Main;

// Add a variable here and it will get automatically saved
@:structInit class SaveVariables {
  	public var storageType:String = 'EXTERNAL';
	public var downScroll:Bool = #if mobile true #else false #end;
	public var middleScroll:Bool = #if mobile true #else false #end;
	public var opponentStrums:Bool = true;
	public var showFPS:Bool = true;
	public var flashing:Bool = true;
	public var autoPause:Bool = true;
	public var antialiasing:Bool = true;
	public var uncappedFPS:Bool = false;
	public var noteSkin:String = 'Default';
	public var lowQuality:Bool = false;
	public var freezeSyncDelay:Bool = false;
	public var shaders:Bool = #if android false #else true #end;
	// Do NOT always force gpu caching cause it kills a lot of mid-low end pcs, leave it up to the player
	public var cacheOnGPU:Bool = false;
	public var framerate:Int = #if android 90 #else 60 #end;
	public var camZooms:Bool = true;
	public var hideHud:Bool = false;
	public var noteOffset:Int = 0;
	public var ghostTapping:Bool = #if mobile true #else false #end;
	public var scoreZoom:Bool = true;
	public var noReset:Bool = false;
	public var healthBarAlpha:Float = 1;
	public var hitsoundVolume:Float = 0;
	public var checkForUpdates:Bool = true;
	public var comboStacking:Bool = true;
	public var shaderQuality:Float = #if desktop 1 #else 0.5 #end;
	#if mobile
	public var controlsType:String = 'psych';
	public var middlescrollType:String = 'pc';
	public var hitboxPosition:String = 'bottom';
	public var defHitboxAlpha:Float = 0;
	public var pressHitboxAlpha:Float = 0.3;
	public var slideMechanic:Bool = true;
	public var mobileOpponentNotes:Bool = true;
	public var visiblePauseButton:Bool = true;
	public var dpadScale:Float = 1;
	public var dpadAlpha:Float = 0.8;
	#end
	public var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', 
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		// -kade
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public var comboOffset:Array<Int> = [0, 0, 0, 0];
	public var ratingOffset:Int = 0;
	public var sickWindow:Float = 45.0;
	public var goodWindow:Float = 90.0;
	public var badWindow:Float = 135.0;
	public var safeFrames:Float = 10.0;
	public var guitarHeroSustains:Bool = false;
	public var discordRPC:Bool = true;
	public var loadingScreen:Bool = true;
	public var language:String = 'auto';
	public var streamedAudio:Bool = false;
}

class ClientPrefs {
	public static var MAX_FRAMERATE:Int = #if ios 60 #else 360 #end;

	public static var data:SaveVariables = {};
	public static var defaultData:SaveVariables = {};

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_up'		=> [W, UP],
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_right'	=> [D, RIGHT],
		
		'ui_up'			=> [W, UP],
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [R],
		'jump'			=> [SPACE, Z],

		'volume_mute'	=> [ZERO],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],

		'debug_1'		=> [SEVEN],
		'debug_2'		=> [EIGHT],

		'dagarden_play'    => [P],
		'dagarden_stop'    => [BACKSPACE],
		'dagarden_rewind'  => [Q],
		'dagarden_forward' => [E],
		'dagarden_loop'    => [L],
		'dagarden_vocals'  => [I]
	];
	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_up'		=> [DPAD_UP, Y],
		'note_left'		=> [DPAD_LEFT, X],
		'note_down'		=> [DPAD_DOWN, A],
		'note_right'	=> [DPAD_RIGHT, B],
		
		'ui_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		
		'accept'		=> [A, START],
		'back'			=> [B],
		'pause'			=> [START],
		'reset'			=> [BACK],
		'jump'			=> [A, X]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;

	public static function resetKeys(controller:Null<Bool> = null) //Null = both, False = Keyboard, True = Controller
	{
		if(controller != true)
			for (key in keyBinds.keys())
				if(defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());

		if(controller != false)
			for (button in gamepadBinds.keys())
				if(defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		while(keyBind != null && keyBind.contains(NONE)) keyBind.remove(NONE);
		while(gamepadBind != null && gamepadBind.contains(NONE)) gamepadBind.remove(NONE);
	}

	public static function loadDefaultKeys()
	{
		defaultKeys = keyBinds.copy();
		defaultButtons = gamepadBinds.copy();
	}

	public static function saveSettings() {
		for (key in Reflect.fields(data))
			Reflect.setField(FlxG.save.data, key, Reflect.field(data, key));

		FlxG.save.flush();

		//Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		var save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'controls_v3', CoolUtil.getSavePath());
		save.data.keyboard = keyBinds;
		save.data.gamepad = gamepadBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs() {
		for (key in Reflect.fields(data))
			if (key != 'gameplaySettings' && Reflect.hasField(FlxG.save.data, key))
				Reflect.setField(data, key, Reflect.field(FlxG.save.data, key));

		if (FlxG.save.data.streamedAudioReset != true)
		{
			FlxG.save.data.streamedAudioReset = true;
			data.streamedAudio = false;
			FlxG.save.data.streamedAudio = false;
			FlxG.save.flush();
		}

		if (data.uncappedFPS)
		{
			data.uncappedFPS = false;
			data.framerate = 60;
			FlxG.save.data.uncappedFPS = false;
			FlxG.save.data.framerate = 60;
			FlxG.save.flush();
		}

		if (data.lowQuality)
		{
			data.lowQuality = false;
			FlxG.save.data.lowQuality = false;
			FlxG.save.flush();
		}

		#if android
		// Migrate existing Android saves once; later user preference changes are preserved.
		if (FlxG.save.data.androidUnlockedDefaultsV1 != true)
		{
			data.framerate = 90;
			data.uncappedFPS = false;
			data.shaders = false;
			data.controlsType = 'psych';
			data.middlescrollType = 'pc';
			FlxG.save.data.framerate = 90;
			FlxG.save.data.uncappedFPS = false;
			FlxG.save.data.shaders = false;
			FlxG.save.data.controlsType = 'psych';
			FlxG.save.data.middlescrollType = 'pc';
			FlxG.save.data.androidUnlockedDefaultsV1 = true;
			FlxG.save.flush();
		}
		#end

		if (data.framerate > MAX_FRAMERATE)
			data.framerate = MAX_FRAMERATE;

		data.camZooms = true;

		FlxG.autoPause = ClientPrefs.data.autoPause;

		if(data.framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = data.framerate;
			FlxG.drawFramerate = data.framerate;
		}
		else
		{
			FlxG.drawFramerate = data.framerate;
			FlxG.updateFramerate = data.framerate;
		}

		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
				data.gameplaySettings.set(name, value);
		}

		FlxSprite.defaultAntialiasing = data.antialiasing;
		
		// flixel automatically saves your volume!
		if(FlxG.save.data.volume != null)
			FlxG.sound.volume = FlxG.save.data.volume;
		if (FlxG.save.data.mute != null)
			FlxG.sound.muted = FlxG.save.data.mute;

		#if DISCORD_ALLOWED DiscordClient.check(); #end

		// controls on a separate save file
		var save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'controls_v3', CoolUtil.getSavePath());
		if(save != null)
		{
			if(save.data.keyboard != null)
			{
				var loadedControls:Map<String, Array<FlxKey>> = save.data.keyboard;
				for (control => keys in loadedControls)
					if(keyBinds.exists(control)) keyBinds.set(control, keys);
			}
			if(save.data.gamepad != null)
			{
				var loadedControls:Map<String, Array<FlxGamepadInputID>> = save.data.gamepad;
				for (control => keys in loadedControls)
					if(gamepadBinds.exists(control)) gamepadBinds.set(control, keys);
			}
			reloadVolumeKeys();
		}
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic = null, ?customDefaultValue:Bool = false):Dynamic
	{
		if(!customDefaultValue) defaultValue = defaultData.gameplaySettings.get(name);
		return /*PlayState.isStoryMode ? defaultValue : */ (data.gameplaySettings.exists(name) ? data.gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		EXETitle.muteKeys = keyBinds.get('volume_mute').copy();
		EXETitle.volumeDownKeys = keyBinds.get('volume_down').copy();
		EXETitle.volumeUpKeys = keyBinds.get('volume_up').copy();
		toggleVolumeKeys(true);
	}
	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		final emptyArray = [];
		FlxG.sound.muteKeys = turnOn ? EXETitle.muteKeys : emptyArray;
		FlxG.sound.volumeDownKeys = turnOn ? EXETitle.volumeDownKeys : emptyArray;
		FlxG.sound.volumeUpKeys = turnOn ? EXETitle.volumeUpKeys : emptyArray;
	}
}
