// "북마크바 토글" 확장의 도우미 프로그램 (크롬 네이티브 메시징 호스트).
//
// 확장에서 메시지 하나를 받고, 응답 하나를 돌려준 뒤 종료한다.
//   {"cmd":"toggle"} : 맨 앞 창이 크롬일 때만 Ctrl+Shift+B를 보낸다.
//   {"cmd":"check"}  : 키는 보내지 않고 맨 앞 창의 프로세스 이름만 알려준다. (점검용)
//   {"cmd":"ping"}   : 연결 확인용.
//
// 메시지 형식: 4바이트 길이(리틀 엔디언) + UTF-8 JSON. 크롬 네이티브 메시징 규약을 따른다.
// .NET Framework 4.x 의 csc.exe(C# 5)로 컴파일하므로 최신 C# 문법은 쓰지 않는다.

using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;

internal static class BookmarkBarToggleHost
{
    private const uint INPUT_KEYBOARD = 1;
    private const uint KEYEVENTF_KEYUP = 0x0002;
    private const uint MAPVK_VK_TO_VSC = 0;
    private const ushort VK_SHIFT = 0x10;
    private const ushort VK_CONTROL = 0x11;
    private const ushort VK_B = 0x42;
    private const int MaxMessageBytes = 1024 * 1024;

    [StructLayout(LayoutKind.Sequential)]
    private struct INPUT
    {
        public uint type;
        public InputUnion u;
    }

    // SendInput 의 INPUT 구조체는 union 이라 가장 큰 MOUSEINPUT 크기에 맞춰야 32/64비트 모두에서 맞는다.
    [StructLayout(LayoutKind.Explicit)]
    private struct InputUnion
    {
        [FieldOffset(0)] public MOUSEINPUT mi;
        [FieldOffset(0)] public KEYBDINPUT ki;
        [FieldOffset(0)] public HARDWAREINPUT hi;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MOUSEINPUT
    {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct KEYBDINPUT
    {
        public ushort wVk;
        public ushort wScan;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct HARDWAREINPUT
    {
        public uint uMsg;
        public ushort wParamL;
        public ushort wParamH;
    }

    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);

    [DllImport("user32.dll")]
    private static extern uint MapVirtualKey(uint uCode, uint uMapType);

    private static int Main(string[] args)
    {
        Stream input = Console.OpenStandardInput();
        Stream output = Console.OpenStandardOutput();

        string response;
        try
        {
            response = Handle(ReadMessage(input));
        }
        catch (Exception ex)
        {
            response = Result(false, "exception", ex.Message, null);
        }

        WriteMessage(output, response);
        return 0;
    }

    private static string Handle(string request)
    {
        string cmd = GetCommand(request);
        if (cmd == "ping")
        {
            return "{\"ok\":true,\"pong\":true}";
        }

        string foreground = GetForegroundProcessName();
        if (cmd == "check")
        {
            return Result(true, null, null, foreground);
        }

        // 다른 프로그램에 Ctrl+Shift+B 가 잘못 들어가지 않도록, 맨 앞 창이 크롬일 때만 보낸다.
        if (!string.Equals(foreground, "chrome", StringComparison.OrdinalIgnoreCase))
        {
            return Result(false, "not_chrome_foreground", foreground, foreground);
        }

        string error = SendCtrlShiftB();
        if (error != null)
        {
            return Result(false, "event_failed", error, foreground);
        }
        return Result(true, null, null, foreground);
    }

    private static string GetCommand(string request)
    {
        Match m = Regex.Match(request ?? "", "\"cmd\"\\s*:\\s*\"([a-z_]+)\"");
        return m.Success ? m.Groups[1].Value : "toggle";
    }

    private static string GetForegroundProcessName()
    {
        IntPtr hwnd = GetForegroundWindow();
        if (hwnd == IntPtr.Zero)
        {
            return "";
        }

        uint pid;
        GetWindowThreadProcessId(hwnd, out pid);
        if (pid == 0)
        {
            return "";
        }

        try
        {
            using (Process p = Process.GetProcessById((int)pid))
            {
                return p.ProcessName;
            }
        }
        catch (ArgumentException)
        {
            return "";
        }
    }

    private static string SendCtrlShiftB()
    {
        INPUT[] inputs = new INPUT[]
        {
            Key(VK_CONTROL, false),
            Key(VK_SHIFT, false),
            Key(VK_B, false),
            Key(VK_B, true),
            Key(VK_SHIFT, true),
            Key(VK_CONTROL, true)
        };

        uint sent = SendInput((uint)inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT)));
        if (sent != inputs.Length)
        {
            return "SendInput sent " + sent + "/" + inputs.Length + ", Win32 error " + Marshal.GetLastWin32Error();
        }
        return null;
    }

    private static INPUT Key(ushort vk, bool keyUp)
    {
        INPUT i = new INPUT();
        i.type = INPUT_KEYBOARD;
        i.u.ki.wVk = vk;
        i.u.ki.wScan = (ushort)MapVirtualKey(vk, MAPVK_VK_TO_VSC);
        i.u.ki.dwFlags = keyUp ? KEYEVENTF_KEYUP : 0;
        return i;
    }

    private static string ReadMessage(Stream input)
    {
        byte[] lengthBytes = ReadExactly(input, 4);
        if (lengthBytes == null)
        {
            return "";
        }

        int length = BitConverter.ToInt32(lengthBytes, 0);
        if (length <= 0 || length > MaxMessageBytes)
        {
            return "";
        }

        byte[] body = ReadExactly(input, length);
        return body == null ? "" : Encoding.UTF8.GetString(body);
    }

    private static byte[] ReadExactly(Stream input, int count)
    {
        byte[] buffer = new byte[count];
        int offset = 0;
        while (offset < count)
        {
            int read = input.Read(buffer, offset, count - offset);
            if (read <= 0)
            {
                return null;
            }
            offset += read;
        }
        return buffer;
    }

    private static void WriteMessage(Stream output, string json)
    {
        byte[] body = new UTF8Encoding(false).GetBytes(json);
        byte[] length = BitConverter.GetBytes(body.Length);
        output.Write(length, 0, length.Length);
        output.Write(body, 0, body.Length);
        output.Flush();
    }

    private static string Result(bool ok, string error, string detail, string foreground)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("{\"ok\":").Append(ok ? "true" : "false");
        if (error != null)
        {
            sb.Append(",\"error\":").Append(JsonString(error));
        }
        if (detail != null)
        {
            sb.Append(",\"detail\":").Append(JsonString(detail));
        }
        if (foreground != null)
        {
            sb.Append(",\"foreground\":").Append(JsonString(foreground));
        }
        sb.Append("}");
        return sb.ToString();
    }

    private static string JsonString(string value)
    {
        StringBuilder sb = new StringBuilder("\"");
        foreach (char c in value)
        {
            switch (c)
            {
                case '"': sb.Append("\\\""); break;
                case '\\': sb.Append("\\\\"); break;
                case '\n': sb.Append("\\n"); break;
                case '\r': sb.Append("\\r"); break;
                case '\t': sb.Append("\\t"); break;
                default:
                    if (c < 0x20)
                    {
                        sb.Append("\\u").Append(((int)c).ToString("x4"));
                    }
                    else
                    {
                        sb.Append(c);
                    }
                    break;
            }
        }
        return sb.Append("\"").ToString();
    }
}
