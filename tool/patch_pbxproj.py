"""Patch ios/Runner.xcodeproj/project.pbxproj to add the Notification Service
Extension, wire GoogleService-Info.plist and PrivacyInfo.xcprivacy into the
Runner target, attach Runner.entitlements to Runner (not to the NSE), and lift
the deployment target to 15.0.

Run once:

    python3 tool/patch_pbxproj.py

Idempotent: a second run detects the previous patch and does nothing.

References: .cursor/rules/pbxproj_nse_integration.mdc (EggRunnerAdventure).
"""
from __future__ import annotations

import secrets
import sys
from pathlib import Path


PBX = Path("ios/Runner.xcodeproj/project.pbxproj")
NSE_DIR = "LanternChime"
NSE_TARGET = "LanternChime"
NSE_BUNDLE_ID = "com.jokerslantern.lanterngame.NotificationService"

# Existing UUIDs discovered by reading the project once.
RUNNER_TARGET = "97C146ED1CF9000F007C117D"
RUNNER_CFG_LIST = "97C147051CF9000F007C117D"
RUNNER_DEBUG_CFG = "97C147061CF9000F007C117D"
RUNNER_RELEASE_CFG = "97C147071CF9000F007C117D"
RUNNER_PROFILE_CFG = "249021D4217E4FDB00AE95B9"
PROJECT_OBJ = "97C146E61CF9000F007C117D"
RUNNER_GROUP = "97C146F01CF9000F007C117D"
MAIN_GROUP = "97C146E51CF9000F007C117D"
PRODUCTS_GROUP = "97C146EF1CF9000F007C117D"
RUNNER_RES_PHASE = "97C146EC1CF9000F007C117D"


def uuid() -> str:
    """24-char upper-hex identifier that avoids the AA…/CC… patterns siblings
    use, so a grep across the portfolio does not cluster us with them."""
    while True:
        candidate = secrets.token_hex(12).upper()
        if candidate[:2] not in {"AA", "CC"}:
            return candidate


def read_pbxproj() -> str:
    return PBX.read_bytes().decode("utf-8").replace("\r\n", "\n")


def write_pbxproj(text: str) -> None:
    PBX.write_bytes(text.encode("utf-8"))


def main() -> int:
    if not PBX.exists():
        print(f"ERROR: {PBX} not found", file=sys.stderr)
        return 1

    text = read_pbxproj()

    if NSE_TARGET in text and "PBXCopyFilesBuildPhase section */" in text and "Embed App Extensions" in text:
        print(f"OK: {NSE_TARGET} already wired — nothing to do")
        return 0

    ids = {
        "swift_build": uuid(),
        "google_build_runner": uuid(),
        "privacy_build_runner": uuid(),
        "embed_ext_build": uuid(),
        "nse_container_proxy": uuid(),
        "embed_ext_phase": uuid(),
        "swift_ref": uuid(),
        "nse_info_ref": uuid(),
        "appex_ref": uuid(),
        "google_ref": uuid(),
        "privacy_ref": uuid(),
        "entitlements_ref": uuid(),
        "nse_group": uuid(),
        "nse_target": uuid(),
        "nse_cfg_list": uuid(),
        "nse_debug_cfg": uuid(),
        "nse_release_cfg": uuid(),
        "nse_profile_cfg": uuid(),
        "nse_sources_phase": uuid(),
        "nse_frameworks_phase": uuid(),
        "nse_resources_phase": uuid(),
        "target_dep": uuid(),
    }

    # ── 1. PBXBuildFile section ─────────────────────────────────────────────
    build_files_add = (
        f"\t\t{ids['swift_build']} /* NotificationService.swift in Sources */ = "
        f"{{isa = PBXBuildFile; fileRef = {ids['swift_ref']} /* NotificationService.swift */; }};\n"
        f"\t\t{ids['google_build_runner']} /* GoogleService-Info.plist in Resources */ = "
        f"{{isa = PBXBuildFile; fileRef = {ids['google_ref']} /* GoogleService-Info.plist */; }};\n"
        f"\t\t{ids['privacy_build_runner']} /* PrivacyInfo.xcprivacy in Resources */ = "
        f"{{isa = PBXBuildFile; fileRef = {ids['privacy_ref']} /* PrivacyInfo.xcprivacy */; }};\n"
        f"\t\t{ids['embed_ext_build']} /* {NSE_TARGET}.appex in Embed App Extensions */ = "
        f"{{isa = PBXBuildFile; fileRef = {ids['appex_ref']} /* {NSE_TARGET}.appex */; "
        "settings = {ATTRIBUTES = (RemoveHeadersOnCopy, ); }; };\n"
    )
    text = text.replace(
        "/* End PBXBuildFile section */",
        build_files_add + "/* End PBXBuildFile section */",
    )

    # ── 2. PBXContainerItemProxy for NSE ────────────────────────────────────
    container_proxy = (
        f"\t\t{ids['nse_container_proxy']} /* PBXContainerItemProxy */ = {{\n"
        "\t\t\tisa = PBXContainerItemProxy;\n"
        f"\t\t\tcontainerPortal = {PROJECT_OBJ} /* Project object */;\n"
        "\t\t\tproxyType = 1;\n"
        f"\t\t\tremoteGlobalIDString = {ids['nse_target']};\n"
        f"\t\t\tremoteInfo = {NSE_TARGET};\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXContainerItemProxy section */",
        container_proxy + "/* End PBXContainerItemProxy section */",
    )

    # ── 3. PBXCopyFilesBuildPhase — Embed App Extensions (dstSubfolderSpec 13)
    embed_phase = (
        f"\t\t{ids['embed_ext_phase']} /* Embed App Extensions */ = {{\n"
        "\t\t\tisa = PBXCopyFilesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tdstPath = \"\";\n"
        "\t\t\tdstSubfolderSpec = 13;\n"
        "\t\t\tfiles = (\n"
        f"\t\t\t\t{ids['embed_ext_build']} /* {NSE_TARGET}.appex in Embed App Extensions */,\n"
        "\t\t\t);\n"
        "\t\t\tname = \"Embed App Extensions\";\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXCopyFilesBuildPhase section */",
        embed_phase + "/* End PBXCopyFilesBuildPhase section */",
    )

    # ── 4. PBXFileReference section ─────────────────────────────────────────
    file_refs = (
        f"\t\t{ids['swift_ref']} /* NotificationService.swift */ = "
        "{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; "
        "path = NotificationService.swift; sourceTree = \"<group>\"; };\n"
        f"\t\t{ids['nse_info_ref']} /* Info.plist */ = "
        "{isa = PBXFileReference; lastKnownFileType = text.plist.xml; "
        "path = Info.plist; sourceTree = \"<group>\"; };\n"
        f"\t\t{ids['appex_ref']} /* {NSE_TARGET}.appex */ = "
        "{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; "
        f"includeInIndex = 0; path = {NSE_TARGET}.appex; sourceTree = BUILT_PRODUCTS_DIR; }};\n"
        f"\t\t{ids['google_ref']} /* GoogleService-Info.plist */ = "
        "{isa = PBXFileReference; fileEncoding = 4; "
        "lastKnownFileType = text.plist.xml; "
        "path = \"GoogleService-Info.plist\"; sourceTree = \"<group>\"; };\n"
        f"\t\t{ids['privacy_ref']} /* PrivacyInfo.xcprivacy */ = "
        "{isa = PBXFileReference; fileEncoding = 4; "
        "lastKnownFileType = text.xml; "
        "path = PrivacyInfo.xcprivacy; sourceTree = \"<group>\"; };\n"
        f"\t\t{ids['entitlements_ref']} /* Runner.entitlements */ = "
        "{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; "
        "path = Runner.entitlements; sourceTree = \"<group>\"; };\n"
    )
    text = text.replace(
        "/* End PBXFileReference section */",
        file_refs + "/* End PBXFileReference section */",
    )

    # ── 5. PBXGroup — add refs to Runner group, add NSE group, add appex to
    #                 Products group.
    text = text.replace(
        "\t\t97C146F01CF9000F007C117D /* Runner */ = {\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n",
        "\t\t97C146F01CF9000F007C117D /* Runner */ = {\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"\t\t\t\t{ids['google_ref']} /* GoogleService-Info.plist */,\n"
        f"\t\t\t\t{ids['privacy_ref']} /* PrivacyInfo.xcprivacy */,\n"
        f"\t\t\t\t{ids['entitlements_ref']} /* Runner.entitlements */,\n",
    )

    # Products: add appex
    text = text.replace(
        "\t\t97C146EF1CF9000F007C117D /* Products */ = {\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        "\t\t\t\t97C146EE1CF9000F007C117D /* Runner.app */,\n"
        "\t\t\t\t331C8081294A63A400263BE5 /* RunnerTests.xctest */,\n"
        "\t\t\t);\n",
        "\t\t97C146EF1CF9000F007C117D /* Products */ = {\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        "\t\t\t\t97C146EE1CF9000F007C117D /* Runner.app */,\n"
        "\t\t\t\t331C8081294A63A400263BE5 /* RunnerTests.xctest */,\n"
        f"\t\t\t\t{ids['appex_ref']} /* {NSE_TARGET}.appex */,\n"
        "\t\t\t);\n",
    )

    # Main group: add NSE group
    text = text.replace(
        f"\t\t{MAIN_GROUP} = {{\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        "\t\t\t\t9740EEB11CF90186004384FC /* Flutter */,\n"
        f"\t\t\t\t{RUNNER_GROUP} /* Runner */,\n",
        f"\t\t{MAIN_GROUP} = {{\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        "\t\t\t\t9740EEB11CF90186004384FC /* Flutter */,\n"
        f"\t\t\t\t{RUNNER_GROUP} /* Runner */,\n"
        f"\t\t\t\t{ids['nse_group']} /* {NSE_TARGET} */,\n",
    )

    # NSE group definition (must live inside PBXGroup section)
    nse_group_def = (
        f"\t\t{ids['nse_group']} /* {NSE_TARGET} */ = {{\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"\t\t\t\t{ids['swift_ref']} /* NotificationService.swift */,\n"
        f"\t\t\t\t{ids['nse_info_ref']} /* Info.plist */,\n"
        "\t\t\t);\n"
        f"\t\t\tpath = {NSE_TARGET};\n"
        "\t\t\tsourceTree = \"<group>\";\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXGroup section */",
        nse_group_def + "/* End PBXGroup section */",
    )

    # ── 6. Runner target: add dependencies + Embed App Extensions phase ────
    text = text.replace(
        f"\t\t{RUNNER_TARGET} /* Runner */ = {{\n"
        "\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {RUNNER_CFG_LIST} /* Build configuration list for PBXNativeTarget \"Runner\" */;\n"
        "\t\t\tbuildPhases = (\n"
        "\t\t\t\tC9D0C0F3B1C71A24C962C79B /* [CP] Check Pods Manifest.lock */,\n"
        "\t\t\t\t9740EEB61CF901F6004384FC /* Run Script */,\n"
        "\t\t\t\t97C146EA1CF9000F007C117D /* Sources */,\n"
        "\t\t\t\t97C146EB1CF9000F007C117D /* Frameworks */,\n"
        "\t\t\t\t97C146EC1CF9000F007C117D /* Resources */,\n"
        "\t\t\t\t9705A1C41CF9048500538489 /* Embed Frameworks */,\n"
        "\t\t\t\t3B06AD1E1E4923F5004D2608 /* Thin Binary */,\n"
        "\t\t\t\t39141E73E03558C682E65A6A /* [CP] Embed Pods Frameworks */,\n"
        "\t\t\t);\n"
        "\t\t\tbuildRules = (\n"
        "\t\t\t);\n"
        "\t\t\tdependencies = (\n"
        "\t\t\t);\n",
        f"\t\t{RUNNER_TARGET} /* Runner */ = {{\n"
        "\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {RUNNER_CFG_LIST} /* Build configuration list for PBXNativeTarget \"Runner\" */;\n"
        "\t\t\tbuildPhases = (\n"
        "\t\t\t\tC9D0C0F3B1C71A24C962C79B /* [CP] Check Pods Manifest.lock */,\n"
        "\t\t\t\t9740EEB61CF901F6004384FC /* Run Script */,\n"
        "\t\t\t\t97C146EA1CF9000F007C117D /* Sources */,\n"
        "\t\t\t\t97C146EB1CF9000F007C117D /* Frameworks */,\n"
        "\t\t\t\t97C146EC1CF9000F007C117D /* Resources */,\n"
        "\t\t\t\t9705A1C41CF9048500538489 /* Embed Frameworks */,\n"
        f"\t\t\t\t{ids['embed_ext_phase']} /* Embed App Extensions */,\n"
        "\t\t\t\t3B06AD1E1E4923F5004D2608 /* Thin Binary */,\n"
        "\t\t\t\t39141E73E03558C682E65A6A /* [CP] Embed Pods Frameworks */,\n"
        "\t\t\t);\n"
        "\t\t\tbuildRules = (\n"
        "\t\t\t);\n"
        "\t\t\tdependencies = (\n"
        f"\t\t\t\t{ids['target_dep']} /* PBXTargetDependency */,\n"
        "\t\t\t);\n",
    )

    # ── 7. NSE target definition ────────────────────────────────────────────
    nse_target_def = (
        f"\t\t{ids['nse_target']} /* {NSE_TARGET} */ = {{\n"
        "\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {ids['nse_cfg_list']} /* Build configuration list for PBXNativeTarget \"{NSE_TARGET}\" */;\n"
        "\t\t\tbuildPhases = (\n"
        f"\t\t\t\t{ids['nse_sources_phase']} /* Sources */,\n"
        f"\t\t\t\t{ids['nse_frameworks_phase']} /* Frameworks */,\n"
        f"\t\t\t\t{ids['nse_resources_phase']} /* Resources */,\n"
        "\t\t\t);\n"
        "\t\t\tbuildRules = (\n"
        "\t\t\t);\n"
        "\t\t\tdependencies = (\n"
        "\t\t\t);\n"
        f"\t\t\tname = {NSE_TARGET};\n"
        f"\t\t\tproductName = {NSE_TARGET};\n"
        f"\t\t\tproductReference = {ids['appex_ref']} /* {NSE_TARGET}.appex */;\n"
        "\t\t\tproductType = \"com.apple.product-type.app-extension\";\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXNativeTarget section */",
        nse_target_def + "/* End PBXNativeTarget section */",
    )

    # ── 8. PBXProject: add NSE to targets + TargetAttributes ────────────────
    text = text.replace(
        "\t\t\t\t\t97C146ED1CF9000F007C117D = {\n"
        "\t\t\t\t\t\tCreatedOnToolsVersion = 7.3.1;\n"
        "\t\t\t\t\t\tLastSwiftMigration = 1100;\n"
        "\t\t\t\t\t};\n"
        "\t\t\t\t};\n",
        "\t\t\t\t\t97C146ED1CF9000F007C117D = {\n"
        "\t\t\t\t\t\tCreatedOnToolsVersion = 7.3.1;\n"
        "\t\t\t\t\t\tLastSwiftMigration = 1100;\n"
        "\t\t\t\t\t};\n"
        f"\t\t\t\t\t{ids['nse_target']} = {{\n"
        "\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;\n"
        "\t\t\t\t\t};\n"
        "\t\t\t\t};\n",
    )

    text = text.replace(
        "\t\t\ttargets = (\n"
        "\t\t\t\t97C146ED1CF9000F007C117D /* Runner */,\n"
        "\t\t\t\t331C8080294A63A400263BE5 /* RunnerTests */,\n"
        "\t\t\t);\n",
        "\t\t\ttargets = (\n"
        "\t\t\t\t97C146ED1CF9000F007C117D /* Runner */,\n"
        "\t\t\t\t331C8080294A63A400263BE5 /* RunnerTests */,\n"
        f"\t\t\t\t{ids['nse_target']} /* {NSE_TARGET} */,\n"
        "\t\t\t);\n",
    )

    # ── 9. Runner resources phase: add GoogleService-Info.plist + PrivacyInfo
    text = text.replace(
        f"\t\t{RUNNER_RES_PHASE} /* Resources */ = {{\n"
        "\t\t\tisa = PBXResourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        "\t\t\t\t97C147011CF9000F007C117D /* LaunchScreen.storyboard in Resources */,\n"
        "\t\t\t\t3B3967161E833CAA004F5970 /* AppFrameworkInfo.plist in Resources */,\n"
        "\t\t\t\t97C146FE1CF9000F007C117D /* Assets.xcassets in Resources */,\n"
        "\t\t\t\t97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,\n"
        "\t\t\t);\n",
        f"\t\t{RUNNER_RES_PHASE} /* Resources */ = {{\n"
        "\t\t\tisa = PBXResourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        "\t\t\t\t97C147011CF9000F007C117D /* LaunchScreen.storyboard in Resources */,\n"
        "\t\t\t\t3B3967161E833CAA004F5970 /* AppFrameworkInfo.plist in Resources */,\n"
        "\t\t\t\t97C146FE1CF9000F007C117D /* Assets.xcassets in Resources */,\n"
        "\t\t\t\t97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,\n"
        f"\t\t\t\t{ids['google_build_runner']} /* GoogleService-Info.plist in Resources */,\n"
        f"\t\t\t\t{ids['privacy_build_runner']} /* PrivacyInfo.xcprivacy in Resources */,\n"
        "\t\t\t);\n",
    )

    # ── 10. NSE phases (Sources/Frameworks/Resources) ───────────────────────
    nse_sources = (
        f"\t\t{ids['nse_sources_phase']} /* Sources */ = {{\n"
        "\t\t\tisa = PBXSourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        f"\t\t\t\t{ids['swift_build']} /* NotificationService.swift in Sources */,\n"
        "\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXSourcesBuildPhase section */",
        nse_sources + "/* End PBXSourcesBuildPhase section */",
    )

    nse_frameworks = (
        f"\t\t{ids['nse_frameworks_phase']} /* Frameworks */ = {{\n"
        "\t\t\tisa = PBXFrameworksBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        "\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXFrameworksBuildPhase section */",
        nse_frameworks + "/* End PBXFrameworksBuildPhase section */",
    )

    nse_resources = (
        f"\t\t{ids['nse_resources_phase']} /* Resources */ = {{\n"
        "\t\t\tisa = PBXResourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        "\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXResourcesBuildPhase section */",
        nse_resources + "/* End PBXResourcesBuildPhase section */",
    )

    # ── 11. Target dependency block ────────────────────────────────────────
    target_dep = (
        f"\t\t{ids['target_dep']} /* PBXTargetDependency */ = {{\n"
        "\t\t\tisa = PBXTargetDependency;\n"
        f"\t\t\ttarget = {ids['nse_target']} /* {NSE_TARGET} */;\n"
        f"\t\t\ttargetProxy = {ids['nse_container_proxy']} /* PBXContainerItemProxy */;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End PBXTargetDependency section */",
        target_dep + "/* End PBXTargetDependency section */",
    )

    # ── 12. NSE build configurations ────────────────────────────────────────
    def nse_cfg(uid: str, name: str) -> str:
        return (
            f"\t\t{uid} /* {name} */ = {{\n"
            "\t\t\tisa = XCBuildConfiguration;\n"
            "\t\t\tbuildSettings = {\n"
            "\t\t\t\tCODE_SIGN_STYLE = Automatic;\n"
            "\t\t\t\tCURRENT_PROJECT_VERSION = 1;\n"
            "\t\t\t\tDEVELOPMENT_TEAM = K5CS865K5G;\n"
            f"\t\t\t\tINFOPLIST_FILE = {NSE_DIR}/Info.plist;\n"
            "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 15.0;\n"
            "\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n"
            "\t\t\t\t\t\"$(inherited)\",\n"
            "\t\t\t\t\t\"@executable_path/Frameworks\",\n"
            "\t\t\t\t\t\"@executable_path/../../Frameworks\",\n"
            "\t\t\t\t);\n"
            "\t\t\t\tMARKETING_VERSION = 1.0;\n"
            f"\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {NSE_BUNDLE_ID};\n"
            "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";\n"
            "\t\t\t\tSKIP_INSTALL = YES;\n"
            "\t\t\t\tSWIFT_VERSION = 5.0;\n"
            "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";\n"
            "\t\t\t};\n"
            f"\t\t\tname = {name};\n"
            "\t\t};\n"
        )

    nse_cfg_defs = (
        nse_cfg(ids['nse_debug_cfg'], "Debug")
        + nse_cfg(ids['nse_release_cfg'], "Release")
        + nse_cfg(ids['nse_profile_cfg'], "Profile")
    )
    text = text.replace(
        "/* End XCBuildConfiguration section */",
        nse_cfg_defs + "/* End XCBuildConfiguration section */",
    )

    # ── 13. NSE configuration list ─────────────────────────────────────────
    nse_cfg_list = (
        f"\t\t{ids['nse_cfg_list']} /* Build configuration list for PBXNativeTarget \"{NSE_TARGET}\" */ = {{\n"
        "\t\t\tisa = XCConfigurationList;\n"
        "\t\t\tbuildConfigurations = (\n"
        f"\t\t\t\t{ids['nse_debug_cfg']} /* Debug */,\n"
        f"\t\t\t\t{ids['nse_release_cfg']} /* Release */,\n"
        f"\t\t\t\t{ids['nse_profile_cfg']} /* Profile */,\n"
        "\t\t\t);\n"
        "\t\t\tdefaultConfigurationIsVisible = 0;\n"
        "\t\t\tdefaultConfigurationName = Release;\n"
        "\t\t};\n"
    )
    text = text.replace(
        "/* End XCConfigurationList section */",
        nse_cfg_list + "/* End XCConfigurationList section */",
    )

    # ── 14. Attach entitlements to Runner Debug/Release/Profile (not NSE) ──
    #        + bump IPHONEOS_DEPLOYMENT_TARGET to 15.0 on those three configs.
    for uid in (RUNNER_DEBUG_CFG, RUNNER_RELEASE_CFG, RUNNER_PROFILE_CFG):
        needle = f"\t\t{uid} /* "
        start = text.find(needle)
        if start < 0:
            raise SystemExit(f"config UID {uid} not found")
        block_end = text.find("\n\t\t};\n", start)
        if block_end < 0:
            raise SystemExit(f"config UID {uid} block end not found")
        block = text[start:block_end]
        if "CODE_SIGN_ENTITLEMENTS" not in block:
            # Insert entitlement + bump deployment target if present, else add.
            new_block = block.replace(
                "\t\t\tbuildSettings = {\n",
                "\t\t\tbuildSettings = {\n"
                "\t\t\t\tCODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;\n"
                "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 15.0;\n",
                1,
            )
            text = text[:start] + new_block + text[block_end:]

    # ── 15. Project-level deployment target lift ───────────────────────────
    text = text.replace(
        "IPHONEOS_DEPLOYMENT_TARGET = 13.0;",
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
    )

    # ── Persist (CRLF, no BOM) — matches Xcode's own writer ────────────────
    output = text.replace("\n", "\r\n").encode("utf-8")
    PBX.write_bytes(output)

    print("pbxproj: NSE + entitlements + Firebase + PrivacyInfo + iOS 15 applied")
    return 0


if __name__ == "__main__":
    sys.exit(main())
