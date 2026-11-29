import path from 'node:path';
import {pathToFileURL} from 'node:url';
const ROOT='C:/Users/lenovo/Desktop/portfolio/Dar-Plus';
const SKILL='C:/Users/lenovo/.codex/plugins/cache/openai-primary-runtime/presentations/26.1123.11515/skills/presentations';
process.env.RUNTIME_NODE_MODULES='C:/Program Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/node/node_modules';
process.env.CODEX_PRIMARY_RUNTIME_NODE_MODULES=process.env.RUNTIME_NODE_MODULES;
const {finalizePresentation}=await import(pathToFileURL(path.join(SKILL,'container_tools/artifact_tool_utils.mjs')).href);
const result=await finalizePresentation({
 workspaceDir:ROOT,
 candidatePath:path.join(ROOT,'presentations/_build_animations/animated-candidate.pptx'),
 finalPath:path.join(ROOT,'presentations/DAR_PLUS_Passeport_Maison_Business_Plan_Anime.pptx'),
 pythonExecutable:'C:/Program Files/WindowsApps/OpenAI.CodexPrimaryRuntime.v26-1123-915-0_26.1123.915.0_x64__3k8sg7r9htsxt/dependencies/python/python.exe',
 integrityValidatorPath:path.join(SKILL,'container_tools/inspect_presentation_package_integrity.py'),
 layoutValidatorPath:path.join(SKILL,'container_tools/inspect_presentation_layout_geometry.py'),
 layoutArgs:['--expected-slide-size-emu','12192000,6858000','--validate-bullet-geometry','--validate-heading-fit',
  '--require-native-table-slide','7','--require-native-table-slide','10','--require-native-table-slide','12',
  '--require-native-table-slide','13','--require-native-table-slide','14','--require-native-table-slide','15','--require-native-table-slide','16'],
 explicitTotalSlideCount:17,
 requiredNativeTableOwnerSlides:[7,10,12,13,14,15,16],
 fontPolicy:{basis:'design',families:['Arial']},
 verifyArtifactToolImport:true,
 receiptPath:path.join(ROOT,'DAR_PLUS_animation_validation.json'),
});
console.log(JSON.stringify(result));
