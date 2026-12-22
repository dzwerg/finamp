"""Check the merged manifest extracted from the actual signed APK."""
import sys
import xml.etree.ElementTree as ET

android = '{http://schemas.android.com/apk/res/android}'
package = 'com.datenzwerg.finamp.eink'
namespace = 'com.unicornsonlsd.finamp'
manifest = ET.parse(sys.argv[1]).getroot()


def names(tag, attribute='name'):
    return {element.get(android + attribute) for element in manifest.iter(tag)}


assert manifest.get('package') == package
assert namespace + '.MainActivity' in names('activity')
assert 'finamp-eink' in names('data', 'scheme') and 'finamp' not in names('data', 'scheme')
providers = {item.get(android + 'name'): item.get(android + 'authorities')
             for item in manifest.iter('provider')}
assert providers[namespace + '.MediaItemContentProvider'] == package
assert all(namespace not in value for value in providers.values())
assert 'com.ryanheise.audioservice.AudioService' in names('service')
assert 'com.ryanheise.audioservice.MediaButtonReceiver' in names('receiver')
assert 'android.media.browse.MediaBrowserService' in names('action')
assert 'com.google.android.gms.car.application' in names('meta-data')
assert 'android.permission.MANAGE_EXTERNAL_STORAGE' not in names('uses-permission')
print('APK manifest verified', package)
