package backend;

#if CRASH_HANDLER
import flixel.FlxG;

import openfl.events.UncaughtErrorEvent;
import openfl.events.ErrorEvent;
import openfl.errors.Error;
import openfl.system.System as OpenFlSystem;
#if sys
import sys.FileSystem;
import sys.io.File;
#end
import haxe.Exception;

import lime.system.System;

import backend.CoolUtil;
import states.EXEMenu;

using StringTools;

enum AudioStatus {
    PAUSE;
    RESUME;
    STOP;
}

class CrashHandler
{
    @:unreflective
    static final LOGS_DIR = #if android "/sdcard/Android/media/com.exeunofficial.vssonicexe.unlocked/logs/" #elseif switch backend.SwitchStorage.LOGS #elseif (mobile) haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + "logs/" #elseif mac backend.CoolUtil.userDataDir("logs/") #else "logs/" #end;

    @:unreflective
    static final CRASH_REPORTS_DIR = #if android "/sdcard/Android/media/com.exeunofficial.vssonicexe.unlocked/crash-reports/" #elseif (mobile) haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + "crash-reports/" #elseif mac backend.CoolUtil.userDataDir("crash-reports/") #else "crash-reports/" #end;

    #if sys
    private static function ensureDirectory(path:String):Void {
        if (FileSystem.exists(path)) return;
        var parent = haxe.io.Path.directory(path);
        if (parent != null && parent != "" && parent != path && !FileSystem.exists(parent)) ensureDirectory(parent);
        FileSystem.createDirectory(path);
    }
    #end

    private static function prepareReportDirectories():Void {
        #if sys
        try {
            ensureDirectory(LOGS_DIR);
            ensureDirectory(CRASH_REPORTS_DIR);
        } catch (e:Dynamic) {
            trace("Could not create Android/media report folders: " + e);
        }
        #end
    }
    
    public static function init():Void
    {
        prepareReportDirectories();
        try {
            openfl.Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtError);
            #if cpp
            untyped __global__.__hxcpp_set_critical_error_handler(onError);
            #elseif hl
            hl.Api.setErrorHandler(onError);
            #end
            #if sys
            openfl.display.Shader.onShaderError = onShaderError;
            #end
        } catch (e:Exception) {
            trace("Failed to initialize crash handler: " + e.message);
        }
    }

    #if sys
    private static function onShaderError(message:String, shaderType:String):Void
    {
        saveShaderLog(message, shaderType);
        lime.utils.Log.error('Error compiling $shaderType shader $message');
    }

    private static function saveShaderLog(message:String, shaderType:String):Void
    {
        try {
            ensureDirectory(LOGS_DIR);

            var now = Date.now();
            var timestamp = '${now.getFullYear()}-${lpad(Std.string(now.getMonth() + 1), "0", 2)}'
                + '-${lpad(Std.string(now.getDate()), "0", 2)}_${lpad(Std.string(now.getHours()), "0", 2)}'
                + '-${lpad(Std.string(now.getMinutes()), "0", 2)}-${lpad(Std.string(now.getSeconds()), "0", 2)}';

            var log = new StringBuf();
            log.add('======================= SHADER ERROR =======================\n\n');
            log.add('TIME: ${now.toString()}\n');
            log.add('TYPE: $shaderType\n');
            log.add('OS: ${getOsInfo()}\n');
            log.add('GPU: ${getGpuInfo()}\n');
            log.add('GL: ${getGlInfo()}\n');
            log.add('\n------ COMPILER OUTPUT ------\n$message\n');

            var source:String = Reflect.field(openfl.display.Shader, "lastFailedShaderSource");
            if (source != null) {
                log.add('\n------ SHADER SOURCE ------\n');
                var n = 1;
                for (line in source.split("\n"))
                    log.add('${lpad(Std.string(n++), " ", 4)} | $line\n');
            }

            File.saveContent(LOGS_DIR + 'shader_error_$timestamp.txt', log.toString());
        } catch (e:Dynamic) {
            trace('Failed to save shader log: $e');
        }
    }

    private static function getGlInfo():String
    {
        try {
            @:privateAccess {
                var gl = FlxG.stage?.context3D?.gl;
                if (gl != null)
                    return 'vendor=${gl.getParameter(gl.VENDOR)} renderer=${gl.getParameter(gl.RENDERER)} version=${gl.getParameter(gl.VERSION)} glsl=${gl.getParameter(gl.SHADING_LANGUAGE_VERSION)}';
            }
        } catch (e:Dynamic) {}

        return "Unknown GL";
    }
    #end

    private static function onUncaughtError(e:UncaughtErrorEvent):Void
    {
        e.preventDefault();
        e.stopPropagation();
        e.stopImmediatePropagation();

        var message = parseErrorMessage(e.error);
        var stack = formatExceptionStack(haxe.CallStack.exceptionStack());
        
        handleCrash(message, stack);
    }

    #if (cpp || hl)
    private static function onError(message:Dynamic):Void
    {
        var log = [];
        if (message != null && Std.string(message).length > 0)
            log.push(Std.string(message));
            
        log.push(formatExceptionStack(haxe.CallStack.exceptionStack(true)));
        handleCrash(log.join('\n'), "");
    }
    #end

    private static function parseErrorMessage(error:Dynamic):String
    {
        return if (Std.isOfType(error, Error)) {
            cast(error, Error).message;
        } else if (Std.isOfType(error, ErrorEvent)) {
            cast(error, ErrorEvent).text;
        } else {
            Std.string(error);
        }
    }

    private static function formatExceptionStack(stack:Array<haxe.CallStack.StackItem>):String {
        var result = "";
        for (item in stack) {
            switch(item) {
                case FilePos(item, file, line):
                    result += 'at ${formatStackItem(item)} ($file: $line line)\n';
                    
                case Method(classname, method):
                    result += 'in ${classname}.$method\n';
                    
                case Module(module):
                    result += 'in module $module\n';
                    
                case CFunction:
                    result += "in C function\n";
                    
                case _:
                    result += 'in ${Std.string(item)}\n';
            }
        }
        return result;
    }

    private static function formatStackItem(item:haxe.CallStack.StackItem):String {
        return switch(item) {
            case Method(classname, method): '$classname.$method';
            case Module(module): 'module $module';
            case CFunction: "C function";
            case FilePos(_, file, line): '$file:$line';
            case _: Std.string(item);
        };
    }

    private static function handleCrash(message:String, stack:String):Void
    {
        var fullError = 'CRASH DETAILS:\n$message\n\nSTACK TRACE:\n$stack';
        
        #if sys
        saveCrashLog(fullError);
        #end
        
        switchAudioStatus(PAUSE);
        showErrorPopup(fullError);
        
        try {
            switchAudioStatus(RESUME);

            FlxG.sound.playMusic(Assets.getSound('assets/exe/music/menu.ogg'));

            FlxTransitionableState.skipNextTransIn = true;
            FlxTransitionableState.skipNextTransOut = true;
            System.exit(1);
        } catch (e:Dynamic) {
            switchAudioStatus(STOP);
            trace("Failed to switch to EXEMenu: " + e);
            #if sys
            System.exit(1);
            #elseif js
            js.Browser.window.location.reload();
            #end
        }
    }

    private static function switchAudioStatus(status:AudioStatus):Void
    {
        switch(status)
        {
            case PAUSE:
                if (FlxG.sound?.list != null) {
                    for (sound in FlxG.sound.list) {
                        if (sound != null && sound.playing)
                            sound.pause();
                    }
                }
            case RESUME:
                if (FlxG.sound?.list != null) {
                    for (sound in FlxG.sound.list) {
                        if (sound != null && sound.playing)
                            sound.resume();
                    }
                }
            case STOP:
                if (FlxG.sound?.list != null) {
                    for (sound in FlxG.sound.list) {
                        if (sound != null && sound.playing)
                            sound.stop();
                    }
                }
        }
    }

    private static function showErrorPopup(message:String):Void
    {
        try {
            CoolUtil.showPopUp(message, "Error!");
        } catch (e:Dynamic) {
            trace("Failed to show error popup: " + e);
        }
    }

    #if sys
    private static function saveCrashLog(content:String):Void
    {
        try {
            try {
                ensureDirectory(CRASH_REPORTS_DIR);
            } catch (e:Exception) {
                trace('Failed to create logs directory: ${e.message}');
                return;
            }

            var now = Date.now();
            var timestamp = '${now.getFullYear()}-${lpad(Std.string(now.getMonth() + 1), "0", 2)}'
                + '-${lpad(Std.string(now.getDate()), "0", 2)}_${lpad(Std.string(now.getHours()), "0", 2)}'
                + '-${lpad(Std.string(now.getMinutes()), "0", 2)}-${lpad(Std.string(now.getSeconds()), "0", 2)}';

            var fileName = CRASH_REPORTS_DIR + 'crash_$timestamp.txt';

            var logContent = new StringBuf();
            logContent.add('======================= CRASH LOG =======================\n\n');
            logContent.add('CRASH TIME: ${now.toString()}\n');
            logContent.add('\n${content}\n');
            logContent.add('==================== SYSTEM INFORMATION ==================\n\n');

            logContent.add('OS: ${getOsInfo()}\n');

            var arch = "Unknown";
            try {
                arch = Sys.getEnv("PROCESSOR_ARCHITECTURE");
            } catch(e:Dynamic) {}
            logContent.add('Architecture: ${arch.toString().replace("AMD", "ARM")}\n');

            logContent.add('Screen: ${FlxG.stage.window.width}x${FlxG.stage.window.height}\n');

            logContent.add('\n------ HARDWARE INFORMATION ------\n');
            logContent.add('GPU: ${getGpuInfo()}\n');
            logContent.add('RAM: ${getRamInfo()}\n');

            logContent.add('\n------ LIBRARY VERSIONS ------\n');
            logContent.add('Haxe: ${haxe.macro.Compiler.getDefine("haxe")}\n');

            var flxVer = FlxG.VERSION.toString();
            logContent.add('Flixel: ${flxVer.replace("HaxeFlixel ", "")}\n');

            logContent.add('\n------ SYSTEM RESOURCES ------\n');
            logContent.add('Memory Usage: ${Math.round(#if (openfl >= "9.4.0") OpenFlSystem.totalMemoryNumber #else OpenFlSystem.totalMemory #end / 1024 / 1024 * 100)/100} MB\n');

            File.saveContent(fileName, logContent.toString());
        } catch (e:Exception) {
            trace('Failed to save crash log: ${e.message}');
        }
    }
    
    private static function lpad(value:String, pad:String, length:Int):String 
    {
        while (value.length < length) value = pad + value;
        return value;
    }
    
    private static function getOsInfo():String
    {
        #if linux
        try {
            if (FileSystem.exists("/etc/os-release")) {
                for (line in File.getContent("/etc/os-release").split("\n")) {
                    if (line.startsWith("PRETTY_NAME="))
                        return line.substr("PRETTY_NAME=".length).replace('"', "").trim();
                }
            }
        } catch (e:Dynamic) {}

        return "Linux";
        #else
        return '${System.platformLabel} ${System.platformVersion}';
        #end
    }

    private static function getGpuInfo():String
    {
        try {
            var gpuName:String = "N/A";
            @:privateAccess {
                if (FlxG.stage?.context3D?.gl != null) {
                    var renderer = FlxG.stage.context3D.gl.getParameter(FlxG.stage.context3D.gl.RENDERER);
                    if (renderer != null) {
                        gpuName = Std.string(renderer).split("/")[0].trim();
                        if (gpuName != "N/A" && gpuName != "") {
                            return gpuName;
                        }
                    }
                }
            }
        } catch (e:Dynamic) {}

        return "Unknown GPU";
    }
    
    private static function getRamInfo():String 
    {
        try {
            #if sl_windows_api
            var ramInfo:String = winapi.WindowsAPI.obtainRAMInfo(true);
            
            if (ramInfo.indexOf("MB") != -1) {
                var parts = ramInfo.split("MB");
                var ramValueStr = parts[0].trim();
                var ramValue = Std.parseInt(ramValueStr);
                
                if (ramValue != null) {
                    var gb = Math.round(ramValue / 1024 * 100) / 100;
                    var hasTypeInfo = false;
                    var ramType = "";

                    if (parts.length > 1 && parts[1] != null) {
                        var typePart = parts[1].trim();
                        if (typePart.length > 2 && typePart.charAt(0) == '(' && typePart.charAt(typePart.length - 1) == ')') {
                            ramType = typePart.substring(1, typePart.length - 1);
                            if (ramType.length > 0) {
                                hasTypeInfo = true;
                            }
                        }
                    }
                    
                    if (hasTypeInfo) {
                        return '${gb} GB (${ramType})';
                    } else {
                        return '${gb} GB';
                    }
                }
            }
            return "Unknown RAM";
            #else
            // Fallback
            var total = 0.0;
            
            if (Sys.systemName() == "Windows") {
                try {
                    var process = new Process("powershell", ["Get-CimInstance -ClassName Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum | Select-Object Sum"]);
                    var result = process.stdout.readAll().toString();
                    process.close();
                    
                    var lines = result.split("\n");
                    for (line in lines) {
                        if (line.indexOf("Sum") != -1) {
                            var sumStr = line.split(":")[1].trim();
                            total = Std.parseFloat(sumStr);
                            break;
                        }
                    }
                } catch (e:Dynamic) {
                    try {
                        var process = new Process("wmic", ["computersystem", "get", "totalphysicalmemory"]);
                        var result = process.stdout.readAll().toString();
                        process.close();
                        
                        var lines = result.split("\n");
                        for (line in lines) {
                            if (line.trim() != "" && line.indexOf("TotalPhysicalMemory") == -1) {
                                total = Std.parseFloat(line.trim());
                                break;
                            }
                        }
                    } catch (e2:Dynamic) {}
                }
            }
            else if (Sys.systemName() == "Linux") {
                try {
                    var process = new Process("grep", ["MemTotal", "/proc/meminfo"]);
                    var result = process.stdout.readAll().toString();
                    process.close();
                    
                    var tokens = result.split(" ").filter(function(token) return token.trim() != "");
                    if (tokens.length > 1) {
                        total = Std.parseFloat(tokens[1]) * 1024;
                    }
                } catch (e:Dynamic) {}
            }
            else if (Sys.systemName() == "Mac") {
                try {
                    var process = new Process("sysctl", ["-n", "hw.memsize"]);
                    total = Std.parseFloat(process.stdout.readAll().toString().trim());
                    process.close();
                } catch (e:Dynamic) {}
            }
            
            if (!Math.isNaN(total) && total > 0) {
                var gb = Math.round(total / 1024 / 1024 / 1024 * 100) / 100;
                return '${gb} GB';
            }
            #end
        } catch (e:Dynamic) {
            trace("Error getting RAM info: " + e);
        }
        return "Unknown RAM";
    }
    #end
}
#end