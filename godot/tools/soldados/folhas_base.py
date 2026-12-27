import cv2, numpy as np
def espalha(c, al, lim=20):
    k = (al < lim).astype(np.uint8); _, l = cv2.distanceTransformWithLabels(k, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros((l.max() + 1, 3), np.float32); mp[l[k == 0]] = c[k == 0]; return mp[l]
