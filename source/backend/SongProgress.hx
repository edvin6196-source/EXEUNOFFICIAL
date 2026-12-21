package backend;

import flixel.util.FlxSave;
import haxe.Json;

class SongProgress
{
	public static function beatenSongs():Array<String>
	{
		final save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'savedSongs', CoolUtil.getSavePath());
		final songs:Array<String> = save.data.songs;
		return songs ?? [];
	}

	public static function openedSongs():Array<String>
	{
		final save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'savedSongs', CoolUtil.getSavePath());
		final songs:Array<String> = save.data.openedSongs;
		return songs ?? [];
	}

	public static function markOpened(song:String):Void
	{
		final save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'savedSongs', CoolUtil.getSavePath());
		final saved:Null<Array<String>> = save.data.openedSongs;
		final songs:Array<String> = saved ?? [];
		if (songs.contains(song)) return;
		songs.push(song);
		save.data.openedSongs = songs;
		save.flush();
	}

	static function allWeeks(includeHidden:Bool = false):Null<Map<String, WeekData>>
	{
		final keepList = WeekData.weeksList;
		final keepLoaded = WeekData.weeksLoaded;
		WeekData.weeksLoaded = new Map<String, WeekData>();
		var failed:Bool = false;
		try
		{
			WeekData.reloadWeekFiles(false, includeHidden);
		}
		catch (e:Dynamic)
		{
			failed = true;
			trace('Could not load week data for content unlock: ' + e);
		}
		final allLoaded = WeekData.weeksLoaded;
		final loadedAny:Bool = WeekData.weeksList.length > 0;
		WeekData.weeksList = keepList;
		WeekData.weeksLoaded = keepLoaded;
		if (failed || !loadedAny) return null;
		return allLoaded;
	}

	static function weekBeaten(week:WeekData, beaten:Array<String>):Bool
	{
		if (week == null || week.songs == null) return true;
		for (song in week.songs)
		{
			final name:String = Paths.formatToSongPath(song[0]);
			if (name != 'stardust-speedway' && !beaten.contains(name)) return false;
		}
		return true;
	}

	public static function allContentUnlocked():Bool
	{
		final save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'savedSongs', CoolUtil.getSavePath());
		return save.data.allContentUnlocked == true;
	}

	public static function unlockAllContent():Void
	{
		final save:FlxSave = new FlxSave();
		backend.CoolUtil.bindSave(save, 'savedSongs', CoolUtil.getSavePath());
		if (save.data.allContentUnlocked == true) return;

		final weeks = allWeeks(true);
		if (weeks == null)
		{
			trace('Content unlock cancelled: no week data was loaded.');
			return;
		}
		final opened:Array<String> = cast (save.data.openedSongs ?? []);
		for (week in weeks)
		{
			if (week == null || week.songs == null) continue;
			for (song in week.songs)
			{
				final name:String = Paths.formatToSongPath(song[0]);
				if (!opened.contains(name)) opened.push(name);
			}
		}

		for (name in ['fatality', 'burning', 'mania'])
			if (!opened.contains(name)) opened.push(name);

		save.data.openedSongs = opened;
		save.data.allContentUnlocked = true;
		save.flush();
	}

	public static function soundTestComplete():Bool
	{
		final path = 'assets/exe/soundtest/extraCodes.json';
		if (!openfl.utils.Assets.exists(path)) return false;

		var codes:Array<Dynamic> = null;
		try { codes = Json.parse(openfl.utils.Assets.getText(path)); }
		catch (e:Dynamic) { return false; }

		try
		{
			final weeks = allWeeks();
			if (weeks == null) return false;
			final beaten = beatenSongs();
			var anyWeek = false;
			for (code in codes)
			{
				if (code.type != 'week') continue;
				anyWeek = true;
				if (!weekBeaten(weeks.get(code.weekName), beaten)) return false;
			}
			return anyWeek;
		}
		catch (e:Dynamic) { return false; }
	}

	public static function gameComplete():Bool
	{
		try
		{
			final weeks = allWeeks();
			if (weeks == null) return false;
			final beaten = beatenSongs();
			var anyWeek = false;
			for (week in weeks)
			{
				anyWeek = true;
				if (!weekBeaten(week, beaten)) return false;
			}
			return anyWeek;
		}
		catch (e:Dynamic) { return false; }
	}
}
