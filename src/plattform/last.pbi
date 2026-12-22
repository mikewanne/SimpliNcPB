; last.pbi – Auslastung von Prozessor und Arbeitsspeicher für macOS und Linux (Claude, 22.12.2026)
;   LastMessen(@w.LastWerte)   #True = Werte gültig. Prozessor: Mittel aller Kerne seit dem letzten Aufruf (beim ersten Mal -1).
; Beim Speicher zählt nicht „frei“ (das System nutzt freien Speicher absichtlich als Zwischenspeicher), sondern was wirklich
; belegt ist, und die Ampel folgt dem Druck: macOS meldet ihn selbst, unter Linux entscheidet der Anteil „verfügbar“.
EnableExplicit

Structure LastWerte
  Cpu.d                     ; 0..100, -1 = noch unbekannt
  Kerne.i
  Gesamt.q                  ; Bytes
  Belegt.q
  Ausgelagert.q
  Ampel.i                   ; Speicher: 0 gut, 1 eng, 2 kritisch
EndStructure

HeaderSection
#ifdef __APPLE__
  #include <mach/mach.h>
  #include <sys/sysctl.h>
  #include <unistd.h>
  static int last_roh(long long *z) {      /* 0 aktiv, 1 alles (Takte), 2 gesamt, 3 belegt, 4 ausgelagert, 5 Ampel, 6 Kerne */
    static mach_port_t host = 0; host_cpu_load_info_data_t c; vm_statistics64_data_t v; struct xsw_usage sw;
    mach_msg_type_number_t n = HOST_CPU_LOAD_INFO_COUNT; size_t l; int druck = 1; long long ges = 0, seite = sysconf(_SC_PAGESIZE);
    if (!host) host = mach_host_self();
    if (host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&c, &n) != KERN_SUCCESS) return 0;
    z[0] = (long long)c.cpu_ticks[CPU_STATE_USER] + c.cpu_ticks[CPU_STATE_SYSTEM] + c.cpu_ticks[CPU_STATE_NICE];
    z[1] = z[0] + c.cpu_ticks[CPU_STATE_IDLE];
    n = HOST_VM_INFO64_COUNT;
    if (host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&v, &n) != KERN_SUCCESS) return 0;
    l = sizeof ges; if (sysctlbyname("hw.memsize", &ges, &l, 0, 0) != 0) return 0;
    z[2] = ges;
    z[3] = ((long long)v.internal_page_count - v.purgeable_count + v.wire_count + v.compressor_page_count) * seite;
    l = sizeof sw; z[4] = sysctlbyname("vm.swapusage", &sw, &l, 0, 0) == 0 ? (long long)sw.xsu_used : 0;
    l = sizeof druck; if (sysctlbyname("kern.memorystatus_vm_pressure_level", &druck, &l, 0, 0) != 0) druck = 1;
    z[5] = druck >= 4 ? 2 : druck >= 2 ? 1 : 0;
    z[6] = sysconf(_SC_NPROCESSORS_ONLN);
    return 1;
  }
#else
  #include <stdio.h>
  #include <unistd.h>
  static int last_roh(long long *z) {
    FILE *f; char t[256]; long long a[8] = {0}, w, ges = 0, frei = -1, sg = 0, sf = 0; int i;
    if (!(f = fopen("/proc/stat", "r"))) return 0;
    i = fscanf(f, "cpu %lld %lld %lld %lld %lld %lld %lld %lld", a, a+1, a+2, a+3, a+4, a+5, a+6, a+7); fclose(f);
    if (i < 4) return 0;
    z[0] = a[0] + a[1] + a[2] + a[5] + a[6] + a[7]; z[1] = z[0] + a[3] + a[4];
    if (!(f = fopen("/proc/meminfo", "r"))) return 0;
    while (fgets(t, sizeof t, f)) {
      if (sscanf(t, "MemTotal: %lld", &w) == 1) ges = w; else if (sscanf(t, "MemAvailable: %lld", &w) == 1) frei = w;
      else if (sscanf(t, "SwapTotal: %lld", &w) == 1) sg = w; else if (sscanf(t, "SwapFree: %lld", &w) == 1) sf = w;
    }
    fclose(f);
    if (ges <= 0 || frei < 0) return 0;
    z[2] = ges * 1024; z[3] = (ges - frei) * 1024; z[4] = (sg - sf) * 1024;
    z[5] = frei * 100 / ges < 10 ? 2 : frei * 100 / ges < 20 ? 1 : 0;
    z[6] = sysconf(_SC_NPROCESSORS_ONLN);
    return 1;
  }
#endif
EndHeaderSection

Procedure.i LastMessen(*w.LastWerte)
  Protected Dim z.q(7), *z = @z(0), ok.l
  Static aktiv.q, alles.q, letzter.d = -1
  ! v_ok = last_roh((long long*)p_z);
  If Not ok : ProcedureReturn #False : EndIf
  If alles > 0 And z(1) > alles And z(0) >= aktiv : letzter = ClampD(100.0 * (z(0) - aktiv) / (z(1) - alles), 0, 100) : EndIf
  aktiv = z(0) : alles = z(1)
  *w\Cpu = letzter : *w\Kerne = z(6) : *w\Gesamt = z(2) : *w\Belegt = z(3) : *w\Ausgelagert = z(4) : *w\Ampel = z(5)
  ProcedureReturn #True
EndProcedure

Procedure.i LastCpuAmpel(cpu.d)
  If cpu >= 90 : ProcedureReturn 2 : EndIf
  ProcedureReturn Bool(cpu >= 60)
EndProcedure

Procedure.i LastRamProzent(*w.LastWerte)
  If *w\Gesamt <= 0 : ProcedureReturn 0 : EndIf
  ProcedureReturn ClampI(Int(100.0 * *w\Belegt / *w\Gesamt + 0.5), 0, 100)
EndProcedure

Procedure.s LastHinweis(*w.LastWerte)
  Protected t.s = "Prozessor: " + IIfS(Bool(*w\Cpu < 0), "wird gemessen", Str(Int(*w\Cpu + 0.5)) + " %") + " (Mittel über " + Str(*w\Kerne) + " Kerne)" + #LF$
  t + "Arbeitsspeicher: " + FmtGroesse(*w\Belegt) + " von " + FmtGroesse(*w\Gesamt) + " belegt, " + StringField("genug Reserve|wird eng|kritisch", *w\Ampel + 1, "|")
  If *w\Ausgelagert > 0 : t + #LF$ + "Auf die Platte ausgelagert: " + FmtGroesse(*w\Ausgelagert) : EndIf
  ProcedureReturn t + #LF$ + "Klick: genaue Anzeige des Systems öffnen"
EndProcedure
