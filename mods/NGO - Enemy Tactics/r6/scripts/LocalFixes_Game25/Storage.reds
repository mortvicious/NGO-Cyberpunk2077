// Local Fixes - one RedFileSystem storage for the whole package (2026-12-07).
//
// RedFileSystem hands a storage to ONE FileSystem.GetStorage call per game run; a second call is refused and the storage
// is revoked for the rest of the run ("Attempt to access storage "LocalFixes" several times ... permanently revoked").
// Deep Night's log and the freeze log (StatusFlood / DeadeyeLoop) each asked on every line they wrote, so from 2026-12-06
// on only the first line of a run reached the disk: status_flood.log was last written 12-06 16:55 although three freezes
// came after. A Codeware ScriptableService lives for the whole run: it asks once, and every log of ours writes through it.
// (Deep Night itself was removed the same day at the player's wish - kept in dev_tools\retired.)

@if(ModuleExists("RedFileSystem") && ModuleExists("Codeware"))
import RedFileSystem.*

@if(ModuleExists("RedFileSystem") && ModuleExists("Codeware"))
public class LFStorage extends ScriptableService {
  private let m_storage: ref<FileSystemStorage>;
  private let m_asked: Bool;

  private cb func OnLoad() {
    this.Ask();
  }

  private func Ask() -> Void {
    if !this.m_asked {
      this.m_asked = true;
      this.m_storage = FileSystem.GetStorage("LocalFixes");
    }
  }

  // The file of this name in <game>\r6\storages\LocalFixes, or null (no storage, or the name refused).
  public static func Open(name: String) -> ref<File> {
    let s: ref<LFStorage> = GameInstance.GetScriptableServiceContainer().GetService(n"LFStorage") as LFStorage;
    if !IsDefined(s) {
      return null;
    }
    s.Ask();
    if !IsDefined(s.m_storage) {
      return null;
    }
    return s.m_storage.GetFile(name);
  }
}
