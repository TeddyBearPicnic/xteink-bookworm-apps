import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'gamekit'))
import bundle
bundle.bundle(HERE, shared=('ui', 'story', 'mailbox'))
