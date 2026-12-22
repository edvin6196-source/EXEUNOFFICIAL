package mobile.backend;

import lime.system.System as LimeSystem;
import haxe.io.Path;
import haxe.Exception;

import lime.system.System;
import lime.app.Application;
import lime.utils.AssetType;
import openfl.text.Font;
import openfl.Assets;
import haxe.io.Bytes;
#if sys
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
#end

using StringTools;

/** 
* @Authors MaysLastPlay, ArkoseLabs, MarioMaster (MasterX-39), Dechis (dx7405)
* Edits: Wolfie_1985
* Notes: Mays your shit sucks ass
* @version: 0.4.0
**/
typedef CustomStorageModeData = { modes:Array<ModeData> }
typedef ModeData = { Name:String, Folder:String }
class MobileUtil
{
	#if sys
	public static inline function getAssetDirectory():String {
		return #if android getDirectory() #elseif ios lime.system.System.documentsDirectory #else Sys.getCwd() #end;
	}
	#if android
	public static inline function getCustomStoragePath():String
		return AndroidContext.getExternalFilesDir() + '/storageModes.json';
	public static inline function getStorageTypePath():String
		return AndroidContext.getExternalFilesDir() + '/storagetype.txt';

	public static function getCustomStorageDirectories(?doNotSeperate:Bool):Array<String>
	{
		var curJsonFile:String = getCustomStoragePath();
		var ArrayReturn:Array<String> = [];

		if (FileSystem.exists(curJsonFile))
		{
			try {
				var rawJson:String = File.getContent(curJsonFile);
				var parsedData:CustomStorageModeData = haxe.Json.parse(rawJson);

				if (parsedData.modes != null) {
					for (mode in parsedData.modes) {
						if (mode.Name == null || mode.Folder == null) continue;

						if (doNotSeperate)
							// Keeping the "Name|Folder" format, so initDirectory() doesn't break
							ArrayReturn.push(mode.Name + "|" + mode.Folder);
						else
							ArrayReturn.push(mode.Name);
					}
				}
			} catch (e:haxe.Exception) {
				trace("Error parsing storage JSON: " + e.message);
			}
		}
		return ArrayReturn;
	}

	// always force path due to haxe
	public static var currentDirectory:String;
	public static function initDirectory():String {
		var daPath:String = '';
		if (!FileSystem.exists(getStorageTypePath()))
			File.saveContent(getStorageTypePath(), ClientPrefs.data.storageType);

		var curStorageType:String = File.getContent(getStorageTypePath());

		// Android 11+ blocks broad shared-storage access until the user grants the
		// special all-files permission in Settings. Never assume that opening the
		// Settings screen means the permission was granted.
		final hasAllFilesAccess:Bool = AndroidEnvironment.isExternalStorageManager();
		if (curStorageType == 'EXTERNAL' && AndroidVersion.SDK_INT < AndroidVersionCode.R)
			curStorageType = 'EXTERNAL_DATA';

		// Custom paths are only honored when they are app-specific or broad access
		// is actually granted. This prevents accidental writes to shared folders.
		if (curStorageType != 'EXTERNAL' || hasAllFilesAccess)
		{
			for (line in getCustomStorageDirectories(true))
			{
				if (line != null && line != '' && line.startsWith(curStorageType))
				{
					var dat = line.split("|");
					if (dat.length > 1) daPath = dat[1];
				}
			}
		}

		switch(curStorageType) {
			case 'EXTERNAL':
				if (AndroidVersion.SDK_INT >= AndroidVersionCode.R && !hasAllFilesAccess)
					// App-specific Android/media storage is accessible without all-files
					// permission and can be populated through a file manager.
					daPath = "/sdcard/Android/media/com.exeunofficial.vssonicexe.unlocked";
				else
					daPath = "/sdcard/.Vs Sonic";
			case 'EXTERNAL_MEDIA':
				daPath = "/sdcard/Android/media/com.exeunofficial.vssonicexe.unlocked";
			case 'EXTERNAL_DATA':
				daPath = AndroidContext.getExternalFilesDir();
			default:
				if (daPath == null || daPath == '') daPath = AndroidContext.getExternalFilesDir();
		}
		daPath = Path.addTrailingSlash(daPath);
		currentDirectory = daPath;

		// Keep diagnostic folders beside the external game assets so they are
		// easy to locate with Android file managers.
		if (curStorageType == 'EXTERNAL_MEDIA' || (curStorageType == 'EXTERNAL' && AndroidVersion.SDK_INT >= AndroidVersionCode.R && !hasAllFilesAccess))
		{
			for (folder in ['logs', 'crash-reports'])
			{
				final reportPath = Path.join([daPath, folder]);
				try {
					if (!FileSystem.exists(reportPath)) FileSystem.createDirectory(reportPath);
				} catch (e:Dynamic) {
					trace('Could not create report folder $reportPath: $e');
				}
			}
		}

		// The legacy shared .Vs Sonic directory belongs to the original game.
		// Treat it as read-only: never create folders or initialize it from the clone.
		final isLegacySharedStorage:Bool = curStorageType == 'EXTERNAL'
			&& AndroidVersion.SDK_INT >= AndroidVersionCode.R && hasAllFilesAccess;

		if (!isLegacySharedStorage)
		{
			try
			{
				if (!FileSystem.exists(MobileUtil.getAssetDirectory()))
					FileSystem.createDirectory(MobileUtil.getAssetDirectory());
			}
			catch (e:Dynamic)
			{
				trace("Directory not found: " + MobileUtil.getAssetDirectory() + " (" + e + ")");
			}

			try
			{
				if (!FileSystem.exists(MobileUtil.getDirectory() + "contents/"))
					FileSystem.createDirectory(MobileUtil.getDirectory() + "contents/");
			}
			catch (e:Dynamic)
			{
				trace("Directory not found: " + MobileUtil.getDirectory() + "contents/ (" + e + ")");
			}
		}
		else
		{
			if (!FileSystem.isDirectory(MobileUtil.getAssetDirectory() + "assets")
				|| !FileSystem.isDirectory(MobileUtil.getDirectory() + "contents"))
				trace("Shared .Vs Sonic folder is incomplete; leaving it untouched.");
		}

		return daPath;
	}

	/**
	 * Requests Storage Permissions on Android Platform.
	 */
	public static function getPermissions():Void
	{
		// Media-library permissions do not grant access to arbitrary game asset
		// folders. On Android 11+ only request the special access when the user
		// has selected the legacy shared .Vs Sonic directory as the storage mode.
		if (AndroidVersion.SDK_INT < AndroidVersionCode.R)
		{
			AndroidPermissions.requestPermissions(['READ_EXTERNAL_STORAGE', 'WRITE_EXTERNAL_STORAGE']);
			return;
		}

		var wantsSharedStorage:Bool = true;
		try
		{
			if (FileSystem.exists(getStorageTypePath()))
				wantsSharedStorage = File.getContent(getStorageTypePath()) == 'EXTERNAL';
		}
		catch (e:Dynamic)
		{
			trace('Could not read storage mode: ' + e);
		}

		// Do not launch Android Settings during synchronous application startup.
		// The caller immediately initializes paths and mounts assets; opening
		// Settings here races that work and can make the first launch exit before
		// the user returns. Without access initDirectory() safely uses the clone's
		// Android/media folder and mountAssets() explains how to recover.
		if (wantsSharedStorage && !AndroidEnvironment.isExternalStorageManager())
			trace('All-files access is not granted. Using the clone-specific Android/media folder; enable access manually and restart to use /sdcard/.Vs Sonic.');
	}

	public static var lastGettedPermission:Int;
	public static function chmodPermission(fullPath:String) {
		var process = new Process('stat -c %a ${fullPath}');
		var stringOutput:String = process.stdout.readAll().toString();
		process.close();
		lastGettedPermission = Std.parseInt(stringOutput);
	}

	public static function chmod(permissions:Int, fullPath:String) {
		var process = new Process('chmod -R ${permissions} ${fullPath}');

		var exitCode = process.exitCode();
		if (exitCode == 0) 
			trace('Success: Permissions for the ${fullPath} file have been set to (${permissions})');
		else
		{
			var errorOutput = process.stderr.readAll().toString();
			trace('ERROR: Request to change permissions for the (${fullPath}) file failed. Exit Code: ${exitCode}, Error: ${errorOutput}');
		}
		process.close();
	}
	#end

	public static function getDirectory():String
	{
		#if android	
		var _currentDirectory = currentDirectory;
		if (_currentDirectory == null || _currentDirectory == "") {
    	    trace("currentDirectory is null, initializing again...");
    	    _currentDirectory = initDirectory(); 
    	}
		return _currentDirectory;
		#elseif ios
		return LimeSystem.documentsDirectory;
		#else
		return Sys.getCwd();
		#end
	}

	/**
	 * Saves a file to the external storage.
	 */
	public static function save(fileName:String = 'Ye', fileExt:String = '.txt', fileData:String = 'Nice try, but you failed, try again!', ?alert:Bool = true):Void
	{
		final folder:String = #if android haxe.io.Path.addTrailingSlash(AndroidContext.getExternalFilesDir()) + 'exports/saves/' #else Sys.getCwd() + 'saves/' #end;
		try
		{
			if (!FileSystem.exists(folder))
				FileSystem.createDirectory(folder);

			File.saveContent('$folder/$fileName', fileData);
			if (alert)
				Application.current.window.alert('${fileName} has been saved.', "Success!");
		}
		catch (e:Dynamic)
			if (alert)
				Application.current.window.alert('${fileName} couldn\'t be saved.\n${e.message}', "Error!");
			else
				trace('$fileName couldn\'t be saved. (${e.message})');
	}
	#end

	#if ios
	public static function prepareDocumentsFolder():Void
	{
		final readme:String = Path.join([getAssetDirectory(), 'README.txt']);
		try
		{
			if (!FileSystem.exists(readme))
				File.saveContent(readme, 'Copy the "assets" and "contents" folders from the game download into this folder.\n');
		}
		catch (e:Dynamic)
			trace('Could not write $readme ($e)');
	}
	#end

	@:access(lime.utils.AssetLibrary)
	public static function mountAssets():Void
	{
		#if (mobile && sys)
		final rootDirectory:String = getAssetDirectory();
		final assetsRoot:String = Path.join([rootDirectory, 'assets']);

		final hasAssets = () -> FileSystem.exists(assetsRoot) && FileSystem.isDirectory(assetsRoot);

		if (!hasAssets())
		{
			trace('Assets folder not found: $assetsRoot');
			Application.current.window.alert('Game assets were not found.\n\nCopy the "assets" and "contents" folders into this folder:\n' + rootDirectory + '\n\nIf you normally use /sdcard/.Vs Sonic, grant the app "All files access" in Android Settings and restart it. Otherwise, use the app folder shown above. The game will close now.', 'Missing game assets');

			if (!hasAssets())
			{
				System.exit(1);
				return;
			}
		}

		final library = Assets.getLibrary('default');
		if (library == null)
			return;

		function scan(directory:String, idPrefix:String):Void
		{
			for (name in FileSystem.readDirectory(directory))
			{
				if (name.startsWith('.'))
					continue;

				final fullPath:String = directory + '/' + name;
				final id:String = idPrefix + '/' + name;

				if (FileSystem.isDirectory(fullPath))
				{
					scan(fullPath, id);
					continue;
				}

				if (library.types.exists(id))
					continue;

				final size:Int = FileSystem.stat(fullPath).size;
				final type:AssetType = getAssetType(fullPath, size);
				library.paths.set(id, fullPath);
				library.types.set(id, type);
				library.sizes.set(id, size);

				if (type == AssetType.FONT)
					registerFont(fullPath);
			}
		}

		try
		{
			scan(assetsRoot, 'assets');
		}
		catch (e:Dynamic)
			trace('Asset mount error: $e');
		#end
	}

	#if (mobile && sys)
	static function registerFont(path:String):Void
	{
		try
		{
			final font:Font = Font.fromFile(path);
			if (font != null)
				Font.registerFont(font);
		}
		catch (e:Dynamic)
			trace('Font register error: $path ($e)');
	}

	static function getAssetType(path:String, size:Int):AssetType
	{
		return switch (Path.extension(path).toLowerCase())
		{
			case 'png' | 'jpg' | 'jpeg' | 'gif' | 'webp' | 'jxl' | 'astc': AssetType.IMAGE;
			case 'ogg' | 'm4a': size > 1024 * 1024 ? AssetType.MUSIC : AssetType.SOUND;
			case 'mp3' | 'wav' | 'flac': AssetType.SOUND;
			case 'ttf' | 'otf': AssetType.FONT;
			case 'json' | 'xml' | 'txt' | 'frag' | 'vert' | 'lua' | 'hx' | 'csv': AssetType.TEXT;
			default: AssetType.BINARY;
		}
	}
	#end

	#if (mobile && flixel_animate)
	static inline function resolveExternalPath(path:String):String
		return path.startsWith("/") ? path : getDirectory() + path;

	public static function initAnimateAssetOverrides():Void
	{
		final originalExists = animate.FlxAnimateAssets.exists;
		animate.FlxAnimateAssets.exists = function(path, type) {
			return originalExists(path, type) || FileSystem.exists(resolveExternalPath(path));
		};

		final originalGetText = animate.FlxAnimateAssets.getText;
		animate.FlxAnimateAssets.getText = function(path) {
			final result = originalGetText(path);
			if (result != null) return result;
			final fullPath = resolveExternalPath(path);
			return FileSystem.exists(fullPath) ? File.getContent(fullPath) : null;
		};

		final originalGetBytes = animate.FlxAnimateAssets.getBytes;
		animate.FlxAnimateAssets.getBytes = function(path) {
			final result = originalGetBytes(path);
			if (result != null) return result;
			final fullPath = resolveExternalPath(path);
			return FileSystem.exists(fullPath) ? File.getBytes(fullPath) : null;
		};

		final originalGetBitmapData = animate.FlxAnimateAssets.getBitmapData;
		animate.FlxAnimateAssets.getBitmapData = function(path) {
			final result = originalGetBitmapData(path);
			if (result != null) return result;
			final fullPath = resolveExternalPath(path);
			if (!FileSystem.exists(fullPath)) return null;

			if (Path.extension(fullPath) == "astc")
			{
				if (FlxG.stage.context3D == null || !FlxG.stage.context3D.isASTCSupported())
					return null;
				try
				{
					final astcBytes = openfl.utils.ByteArray.fromBytes(File.getBytes(fullPath));
					return openfl.display.BitmapData.fromTexture(FlxG.stage.context3D.createASTCTexture(astcBytes), false);
				}
				catch (e:Dynamic)
				{
					trace('Error loading ASTC from external storage: $fullPath ($e)');
					return null;
				}
			}

			return openfl.display.BitmapData.fromFile(fullPath);
		};

		final originalList = animate.FlxAnimateAssets.list;
		animate.FlxAnimateAssets.list = function(path, ?type, ?library, includeSubDirectories = false) {
			final result = originalList(path, type, library, includeSubDirectories);
			final fullPath = resolveExternalPath(path);
			if (FileSystem.exists(fullPath) && FileSystem.isDirectory(fullPath)) {
				for (file in FileSystem.readDirectory(fullPath)) {
					if (result.indexOf(file) == -1) result.push(file);
				}
			}
			return result;
		};
	}
	#end

	#if ios
	static var _hardwareKeyboardSeen:Bool = false;
	static var _watchingHardwareKeyboard:Bool = false;

	public static function watchHardwareKeyboard():Void
	{
		if (_watchingHardwareKeyboard) return;
		_watchingHardwareKeyboard = true;
		openfl.Lib.current.stage.addEventListener(openfl.events.KeyboardEvent.KEY_DOWN, (_) -> {
			final window = Application.current?.window;
			if (window != null && !window.textInputEnabled) _hardwareKeyboardSeen = true;
		});
	}
	#end

	public static function hasPhysicalKeyboard():Bool
	{
		#if ios
		if (_hardwareKeyboardSeen) return true;
		#elseif android
		try {
			final getDeviceIds:Null<Dynamic> = extension.androidtools.jni.JNICache.createStaticMethod('android/view/InputDevice', 'getDeviceIds', '()[I');
			final getDevice:Null<Dynamic> = extension.androidtools.jni.JNICache.createStaticMethod('android/view/InputDevice', 'getDevice', '(I)Landroid/view/InputDevice;');
			final getKeyboardType:Null<Dynamic> = extension.androidtools.jni.JNICache.createMemberMethod('android/view/InputDevice', 'getKeyboardType', '()I');
			final isVirtual:Null<Dynamic> = extension.androidtools.jni.JNICache.createMemberMethod('android/view/InputDevice', 'isVirtual', '()Z');
			if (getDeviceIds == null || getDevice == null || getKeyboardType == null || isVirtual == null) return false;

			final ids:Array<Int> = getDeviceIds();
			if (ids == null) return false;
			for (id in ids) {
				final device:Dynamic = getDevice(id);
				if (device != null && getKeyboardType(device) == 2 && !isVirtual(device)) return true;
			}
		} catch (e:Dynamic) {
			trace('Keyboard check failed: ' + e);
		}
		#end
		return false;
	}
}
