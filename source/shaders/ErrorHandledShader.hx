package shaders;

import flixel.system.FlxAssets.FlxShader;
import flixel.addons.display.FlxRuntimeShader;
import openfl.display.Shader;
import lime.app.Application;

class ErrorHandledShader extends FlxShader implements IErrorHandler
{
	static var shaderErrorHookInstalled:Bool = false;

	public static function installShaderErrorHook():Void
	{
		if (shaderErrorHookInstalled) return;

		final previous = Shader.onShaderError;
		Shader.onShaderError = function(errorMessage:String, shaderType:String):Void
		{
			ErrorHandledShader.crashSave('OpenFL $shaderType shader', errorMessage, null);
			if (previous != null) previous(errorMessage, shaderType);
		};
		shaderErrorHookInstalled = true;
	}
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}
	public function new(?shaderName:String)
	{
		this.shaderName = shaderName;
		super();
		ErrorHandledShader.installShaderErrorHook();
	}
	
	public static function crashSave(shaderName:String, error:Dynamic, onError:Dynamic) // prevent the app from dying immediately
	{
		if(shaderName == null) shaderName = 'unnamed';
		var alertTitle:String = 'Error on Shader: "$shaderName"';

		trace(error);

		#if !debug
		// Save a crash log on Release builds
		var errMsg:String = "";
		var dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");

		var crashDir:String = #if switch backend.SwitchStorage.LOGS #elseif (mobile) haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + 'crash/' #elseif mac backend.CoolUtil.userDataDir('crash/') #else './crash/' #end;
		var crashLogPath:String = crashDir + 'shader_${shaderName}_${dateNow}.txt';
		try {
			if (!FileSystem.exists(crashDir))
				FileSystem.createDirectory(crashDir);

			File.saveContent(crashLogPath, error);
			Application.current.window.alert('Error log saved at: $crashLogPath', alertTitle);
		} catch (e) {
			trace(e);
			Application.current.window.alert('Couldn\'t save the error log, check the trace log instead.', alertTitle);
		}
		#else
		Application.current.window.alert('Error logs aren\'t created on debug builds, check the trace log instead.', alertTitle);
		#end

		if (onError != null) onError(error);
	}
}

class ErrorHandledRuntimeShader extends FlxRuntimeShader implements IErrorHandler
{
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}
	public function new(?shaderName:String, ?fragmentSource:String, ?vertexSource:String)
	{
		this.shaderName = shaderName;
		super(fragmentSource, vertexSource);
		ErrorHandledShader.installShaderErrorHook();
	}
}

interface IErrorHandler
{
	public var shaderName:String;
	public dynamic function onError(error:Dynamic):Void;
}