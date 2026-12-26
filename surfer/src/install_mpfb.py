# Installs the official MPFB extension into the separate Blender user folder (run.py sets it). Usage: run.py blender install_mpfb.py <mpfb.zip>
import bpy, sys, os
z = os.path.abspath(sys.argv[sys.argv.index('--') + 1])
print('user', bpy.utils.resource_path('USER'))
print(bpy.ops.extensions.package_install_files(filepath=z, repo='user_default', enable_on_install=True))
bpy.ops.wm.save_userpref()
print([m for m in bpy.context.preferences.addons.keys() if 'mpfb' in m])
