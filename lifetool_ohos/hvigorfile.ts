import fs from 'fs'
import path from 'path'
import { appTasks } from '@ohos/hvigor-ohos-plugin';
import { flutterHvigorPlugin } from 'flutter-hvigor-plugin';

const flutterProjectPath = path.dirname(__dirname)
const flutterPropertiesPath = path.join(__dirname, 'local.properties')
const pluginPropertiesPath = path.join(flutterProjectPath, 'ohos', 'local.properties')

// flutter-hvigor-plugin currently resolves app properties from a fixed "ohos" path.
if (fs.existsSync(flutterPropertiesPath)) {
    fs.mkdirSync(path.dirname(pluginPropertiesPath), { recursive: true })
    fs.copyFileSync(flutterPropertiesPath, pluginPropertiesPath)
}

export default {
    system: appTasks,  /* Built-in plugin of Hvigor. It cannot be modified. */
    plugins:[flutterHvigorPlugin(flutterProjectPath)]         /* Custom plugin to extend the functionality of Hvigor. */
}
