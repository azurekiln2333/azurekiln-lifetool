import common from '@ohos.app.ability.common';
import fs from '@ohos.file.fs';
import picker from '@ohos.file.picker';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import AbilityAware from '@ohos/flutter_ohos/src/main/ets/embedding/engine/plugins/ability/AbilityAware';
import { AbilityPluginBinding } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/plugins/ability/AbilityPluginBinding';
import { FlutterPlugin, FlutterPluginBinding } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/plugins/FlutterPlugin';
import MethodCall from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodCall';
import MethodChannel, { MethodCallHandler, MethodResult } from '@ohos/flutter_ohos/src/main/ets/plugin/common/MethodChannel';

const CHANNEL_NAME = 'lifetool/huawei_photo_picker';

interface PickerFile {
  bytes: Uint8Array;
  name: string;
}

export default class HuaweiPhotoPickerPlugin implements FlutterPlugin, AbilityAware, MethodCallHandler {
  private channel: MethodChannel | null = null;
  private context: common.Context | null = null;

  getUniqueClassName(): string {
    return 'HuaweiPhotoPickerPlugin';
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.context = binding.getApplicationContext();
    this.channel = new MethodChannel(binding.getBinaryMessenger(), CHANNEL_NAME);
    this.channel.setMethodCallHandler(this);
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.channel?.setMethodCallHandler(null);
    this.channel = null;
    this.context = null;
  }

  onAttachedToAbility(binding: AbilityPluginBinding): void {
    this.context = binding.getAbility().context;
  }

  onDetachedFromAbility(): void {
    this.context = null;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    switch (call.method) {
      case 'pickImage':
      case 'pickImages':
        this.pickImages(result);
        return;
      case 'pickBackup':
        this.pickBackup(result);
        return;
      case 'saveBackup':
        this.saveBackup(call, result);
        return;
      default:
        result.notImplemented();
    }
  }

  private async pickImages(result: MethodResult): Promise<void> {
    try {
      if (this.context == null) {
        throw new Error('Photo picker is not attached to a UIAbility');
      }

      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 20;
      const selection = await new photoAccessHelper.PhotoViewPicker().select(options);
      const images: Array<PickerFile> = [];
      for (const uri of selection.photoUris) {
        images.push(await this.readUri(uri));
      }
      result.success(images);
    } catch (error) {
      this.sendError(result, error);
    }
  }

  private async pickBackup(result: MethodResult): Promise<void> {
    try {
      if (this.context == null) {
        throw new Error('Document picker is not attached to a UIAbility');
      }
      const options = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['.zip', '.json'];
      options.maxSelectNumber = 1;
      const uris = await new picker.DocumentViewPicker(this.context).select(options);
      if (uris.length === 0) {
        result.success(null);
        return;
      }
      result.success(await this.readUri(uris[0]));
    } catch (error) {
      this.sendError(result, error);
    }
  }

  private async saveBackup(call: MethodCall, result: MethodResult): Promise<void> {
    try {
      if (this.context == null) {
        throw new Error('Document picker is not attached to a UIAbility');
      }
      const rawBytes: Uint8Array = call.argument('bytes') as Uint8Array;
      const name = String(call.argument('name') ?? 'lifetool-backup.zip');
      if (!(rawBytes instanceof Uint8Array)) {
        throw new Error('Backup bytes are missing');
      }
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [name];
      options.fileSuffixChoices = ['ZIP|.zip'];
      const uris = await new picker.DocumentViewPicker(this.context).save(options);
      if (uris.length === 0) {
        result.success(false);
        return;
      }
      const file = await fs.open(uris[0], fs.OpenMode.WRITE_ONLY);
      try {
        const written = await fs.write(file.fd, rawBytes.buffer, {
          length: rawBytes.byteLength,
        });
        if (written !== rawBytes.byteLength) {
          throw new Error('Backup file was not written completely');
        }
      } finally {
        await fs.close(file.fd);
      }
      result.success(true);
    } catch (error) {
      this.sendError(result, error);
    }
  }

  private async readUri(uri: string): Promise<PickerFile> {
    const file = await fs.open(uri);
    try {
      const stat = await fs.stat(file.fd);
      const bytes = new ArrayBuffer(Number(stat.size));
      const bytesRead = await fs.read(file.fd, bytes, { length: bytes.byteLength });
      if (bytesRead !== bytes.byteLength) {
        throw new Error('Photo picker returned incomplete image data');
      }
      return { bytes: new Uint8Array(bytes), name: file.name };
    } finally {
      await fs.close(file.fd);
    }
  }

  private sendError(result: MethodResult, error: Object): void {
    const message = error instanceof Error ? error.message : String(error);
    result.error('PICKER_ERROR', message, null);
  }
}
