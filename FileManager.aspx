<%@ Page Language="C#" AutoEventWireup="true" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.Diagnostics" %>
<%@ Import Namespace="System.Linq" %>
<%@ Import Namespace="System.Web" %>
<%@ Import Namespace="System.Web.UI" %>
<%@ Import Namespace="System.Web.UI.WebControls" %>

<!DOCTYPE html>
<html>
<head runat="server">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Windows Event Log Viewer</title>
    <style>
        *{box-sizing:border-box}body{margin:0;background:#f3f5f8;color:#202938;font:14px Arial,sans-serif}
        .wrap{max-width:1100px;margin:35px auto;padding:0 16px}.panel{background:#fff;border:1px solid #e1e6ed;border-radius:10px;padding:22px;box-shadow:0 4px 18px #18243a0b}
        h1{font-size:22px;margin:0 0 18px}.muted{color:#6b7280}.toolbar{display:flex;gap:9px;flex-wrap:wrap;align-items:center;margin:16px 0}
        input[type=text], select {padding:9px;border:1px solid #ccd3dd;border-radius:6px;max-width:100%}
        button, input[type=submit]{border:0;border-radius:6px;padding:9px 13px;background:#2459d3;color:#fff;cursor:pointer}
        .status{margin:12px 0;color:#146c43;font-weight:bold;}
        .status.Error{color:#bd3030;}
        table{width:100%;border-collapse:collapse;margin-top:12px}
        th,td{text-align:left;padding:11px 9px;border-bottom:1px solid #edf0f4; vertical-align: top;}
        th{color:#687386;font-size:12px;text-transform:uppercase; background:#f9fafb;}
        td{font-size: 13px;}
        .msg {max-width: 600px; overflow-wrap: anywhere; word-break: break-word;}
        .Error {color: #bd3030; font-weight:bold;} 
        .Warning {color: #d97706; font-weight:bold;} 
        .Information {color: #2459d3;}
    </style>
</head>
<body>
<form id="form1" runat="server">
    <div class="wrap">
        <div class="panel">
            <h1>Windows Event Log Viewer <span class="muted" style="font-size:14px;">(Native C# .NET)</span></h1>
            
            <div class="toolbar">
                <asp:DropDownList ID="ddlLogs" runat="server">
                    <asp:ListItem Text="Application" Value="Application" />
                    <asp:ListItem Text="System" Value="System" />
                    <asp:ListItem Text="Security" Value="Security" />
                </asp:DropDownList>
                <asp:TextBox ID="txtSource" runat="server" placeholder="Filter Source (misal: ASP.NET)" />
                <asp:TextBox ID="txtSearch" runat="server" placeholder="Cari teks di dalam log (misal: nama file)" Width="250px" />
                <asp:Button ID="btnRefresh" runat="server" Text="Tampilkan Log" OnClick="btnRefresh_Click" />
            </div>
            
            <asp:Label ID="lblStatus" runat="server" CssClass="status" />
            
            <table>
                <thead>
                    <tr>
                        <th style="width: 150px;">Waktu</th>
                        <th style="width: 100px;">Level</th>
                        <th style="width: 150px;">Source</th>
                        <th>Pesan / Message</th>
                    </tr>
                </thead>
                <tbody>
                    <asp:Repeater ID="rptLogs" runat="server">
                        <ItemTemplate>
                            <tr>
                                <td><%# Eval("TimeGenerated") %></td>
                                <td class='<%# Eval("EntryType") %>'><%# Eval("EntryType") %></td>
                                <td><%# Eval("Source") %></td>
                                <td class="msg"><%# Eval("Message") %></td>
                            </tr>
                        </ItemTemplate>
                    </asp:Repeater>
                </tbody>
            </table>
            <asp:Label ID="lblEmpty" runat="server" Text="Tidak ada log ditemukan." Visible="false" style="display:block; margin-top:20px; color:#6b7280; text-align:center;" />
        </div>
    </div>
</form>
</body>
</html>

<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack) BindLogs();
    }

    protected void btnRefresh_Click(object sender, EventArgs e) { BindLogs(); }

    private void BindLogs()
    {
        string logName = ddlLogs.SelectedValue;
        string sourceFilter = txtSource.Text.Trim();
        string searchFilter = txtSearch.Text.Trim().ToLower();
        int maxEntries = 100; 
        var list = new List<LogItem>();

        try
        {
            if (!EventLog.Exists(logName)) { lblStatus.Text = "Log tidak ditemukan."; return; }
            EventLog log = new EventLog(logName);
            
            // Ambil 500 data terakhir untuk di-filter (agar pencarian lebih luas)
            var entries = log.Entries.Cast<EventLogEntry>()
                .OrderByDescending(entry => entry.TimeGenerated)
                .Take(500)
                .Where(entry => 
                    (string.IsNullOrEmpty(sourceFilter) || entry.Source.Equals(sourceFilter, StringComparison.OrdinalIgnoreCase)) &&
                    (string.IsNullOrEmpty(searchFilter) || entry.Message.ToLower().Contains(searchFilter))
                )
                .Take(maxEntries);

            foreach (var entry in entries)
            {
                list.Add(new LogItem
                {
                    TimeGenerated = entry.TimeGenerated.ToString("yyyy-MM-dd HH:mm:ss"),
                    EntryType = entry.EntryType.ToString(),
                    Source = Server.HtmlEncode(entry.Source),
                    Message = Server.HtmlEncode(entry.Message).Replace("\r\n", "<br/>").Replace("\n", "<br/>")
                });
            }

            if (list.Count > 0)
            {
                rptLogs.DataSource = list;
                rptLogs.DataBind();
                rptLogs.Visible = true;
                lblEmpty.Visible = false;
                lblStatus.Text = "Menampilkan " + list.Count + " log terbaru.";
                lblStatus.CssClass = "status";
            }
            else
            {
                rptLogs.Visible = false;
                lblEmpty.Visible = true;
                lblStatus.Text = "Tidak ada log yang cocok dengan pencarian Anda.";
            }
        }
        catch (UnauthorizedAccessException)
        {
            lblStatus.Text = "AKSES DITOLAK: User IIS tidak memiliki izin membaca log '" + logName + "'.";
            lblStatus.CssClass = "status Error";
            rptLogs.Visible = false;
        }
        catch (Exception ex)
        {
            lblStatus.Text = "Gagal membaca log: " + Server.HtmlEncode(ex.Message);
            lblStatus.CssClass = "status Error";
        }
    }

    public class LogItem
    {
        public string TimeGenerated { get; set; }
        public string EntryType { get; set; }
        public string Source { get; set; }
        public string Message { get; set; }
    }
</script>