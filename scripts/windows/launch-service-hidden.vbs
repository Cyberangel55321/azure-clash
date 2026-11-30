Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File """ & dir & "\start-service.ps1"""
CreateObject("WScript.Shell").Run command, 0, False
